###############################################
#
# RADSAT CNN Service
#
###############################################

KUBOS_CNN_POST_BUILD_HOOKS += CNN_BUILD_CMDS
KUBOS_CNN_INSTALL_STAGING = YES
KUBOS_CNN_POST_INSTALL_STAGING_HOOKS += CNN_INSTALL_STAGING_CMDS
KUBOS_CNN_POST_INSTALL_TARGET_HOOKS += CNN_INSTALL_TARGET_CMDS
KUBOS_CNN_POST_INSTALL_TARGET_HOOKS += CNN_INSTALL_INIT_SYSV

define CNN_BUILD_CMDS
	cd $(KUBOS_DIR) && \
	PATH=$(PATH):~/.cargo/bin && \
	$(KUBOS_CARGO_CROSS_ENV) cargo build --package cnn-service --target $(CARGO_TARGET) --release
endef

define CNN_INSTALL_STAGING_CMDS
	echo '[cnn-service]' > $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo 'uart_bus = ${BR2_KUBOS_CNN_UART_BUS}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo 'uart_baud = ${BR2_KUBOS_CNN_UART_BAUD}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo 'marker_timeout_ms = 30000' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo 'pipeline_timeout_ms = 120000' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo 'image_transfer_timeout_ms = 30000' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo -e 'file_transfer_timeout_ms = 30000\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo '[cnn-service.addr]' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo 'ip = ${BR2_KUBOS_CNN_IP}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
	echo -e 'port = ${BR2_KUBOS_CNN_PORT}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/cnn-service
endef

define CNN_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/sbin
	PATH=$(PATH):~/.cargo/bin:$(HOST_DIR)/bin && \
	$(TARGET_STRIP) $(KUBOS_CARGO_OUTPUT_DIR)/cnn-service
	$(INSTALL) -D -m 0755 $(KUBOS_CARGO_OUTPUT_DIR)/cnn-service \
		$(TARGET_DIR)/usr/sbin

	echo 'CHECK PROCESS kubos-cnn PIDFILE /var/run/cnn-service.pid' > $(TARGET_DIR)/etc/monit.d/kubos-cnn.cfg
	echo '	START PROGRAM = "/etc/init.d/S${BR2_KUBOS_CNN_INIT_LVL}kubos-cnn start"' >> $(TARGET_DIR)/etc/monit.d/kubos-cnn.cfg
	echo '	STOP PROGRAM = "/etc/init.d/S${BR2_KUBOS_CNN_INIT_LVL}kubos-cnn stop"' >> $(TARGET_DIR)/etc/monit.d/kubos-cnn.cfg
	echo '	IF FAILED PORT ${BR2_KUBOS_CNN_PORT} THEN restart' >> $(TARGET_DIR)/etc/monit.d/kubos-cnn.cfg
	echo '	IF ${BR2_KUBOS_CNN_RESTART_COUNT} RESTARTS WITHIN ${BR2_KUBOS_CNN_RESTART_CYCLES} CYCLES THEN EXEC "/sbin/reboot"' \
	>> $(TARGET_DIR)/etc/monit.d/kubos-cnn.cfg
endef

define CNN_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/package/kubos/kubos-cnn/kubos-cnn \
		$(TARGET_DIR)/etc/init.d/S$(BR2_KUBOS_CNN_INIT_LVL)kubos-cnn
endef

kubos-cnn-cargoclean: kubos-cnn-dirclean
	cd $(KUBOS_DIR) && \
	PATH=$(PATH):~/.cargo/bin && \
	cargo clean --package cnn-service

$(eval $(virtual-package))