###############################################
#
# RADSAT Analog IC Service
#
###############################################

KUBOS_ANALOG_IC_POST_BUILD_HOOKS += ANALOG_IC_BUILD_CMDS
KUBOS_ANALOG_IC_INSTALL_STAGING = YES
KUBOS_ANALOG_IC_POST_INSTALL_STAGING_HOOKS += ANALOG_IC_INSTALL_STAGING_CMDS
KUBOS_ANALOG_IC_POST_INSTALL_TARGET_HOOKS += ANALOG_IC_INSTALL_TARGET_CMDS
KUBOS_ANALOG_IC_POST_INSTALL_TARGET_HOOKS += ANALOG_IC_INSTALL_INIT_SYSV

define ANALOG_IC_BUILD_CMDS
	cd $(KUBOS_DIR) && \
	PATH=$(PATH):~/.cargo/bin && \
	$(KUBOS_CARGO_CROSS_ENV) cargo build --package analog-ic-service --target $(CARGO_TARGET) --release
endef

define ANALOG_IC_INSTALL_STAGING_CMDS
	echo '[analog-ic-service]' > $(KUBOS_CONFIG_FRAGMENT_DIR)/analog-ic-service
	echo -e 'bus = ${BR2_KUBOS_ANALOG_IC_BUS}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/analog-ic-service
	echo '[analog-ic-service.addr]' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/analog-ic-service
	echo 'ip = ${BR2_KUBOS_ANALOG_IC_IP}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/analog-ic-service
	echo -e 'port = ${BR2_KUBOS_ANALOG_IC_PORT}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/analog-ic-service
endef

define ANALOG_IC_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/sbin
	PATH=$(PATH):~/.cargo/bin:$(HOST_DIR)/bin && \
	$(TARGET_STRIP) $(KUBOS_CARGO_OUTPUT_DIR)/analog-ic-service
	$(INSTALL) -D -m 0755 $(KUBOS_CARGO_OUTPUT_DIR)/analog-ic-service \
		$(TARGET_DIR)/usr/sbin

	echo 'CHECK PROCESS kubos-analog-ic PIDFILE /var/run/analog-ic-service.pid' > $(TARGET_DIR)/etc/monit.d/kubos-analog-ic.cfg
	echo '	START PROGRAM = "/etc/init.d/S${BR2_KUBOS_ANALOG_IC_INIT_LVL}kubos-analog-ic start"' >> $(TARGET_DIR)/etc/monit.d/kubos-analog-ic.cfg
	echo '	STOP PROGRAM = "/etc/init.d/S${BR2_KUBOS_ANALOG_IC_INIT_LVL}kubos-analog-ic stop"' >> $(TARGET_DIR)/etc/monit.d/kubos-analog-ic.cfg
	echo '	IF FAILED PORT ${BR2_KUBOS_ANALOG_IC_PORT} THEN restart' >> $(TARGET_DIR)/etc/monit.d/kubos-analog-ic.cfg
	echo '	IF ${BR2_KUBOS_ANALOG_IC_RESTART_COUNT} RESTARTS WITHIN ${BR2_KUBOS_ANALOG_IC_RESTART_CYCLES} CYCLES THEN EXEC "/sbin/reboot"' \
	>> $(TARGET_DIR)/etc/monit.d/kubos-analog-ic.cfg
endef

define ANALOG_IC_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/package/kubos/kubos-analog-ic/kubos-analog-ic \
		$(TARGET_DIR)/etc/init.d/S$(BR2_KUBOS_ANALOG_IC_INIT_LVL)kubos-analog-ic
endef

kubos-analog-ic-cargoclean: kubos-analog-ic-dirclean
	cd $(KUBOS_DIR) && \
	PATH=$(PATH):~/.cargo/bin && \
	cargo clean --package analog-ic-service

$(eval $(virtual-package))