###############################################
#
# NovAtel OEM7 Service
#
###############################################

KUBOS_NOVATEL_OEM7_POST_BUILD_HOOKS += OEM7_BUILD_CMDS
KUBOS_NOVATEL_OEM7_INSTALL_STAGING = YES
KUBOS_NOVATEL_OEM7_POST_INSTALL_STAGING_HOOKS += OEM7_INSTALL_STAGING_CMDS
KUBOS_NOVATEL_OEM7_POST_INSTALL_TARGET_HOOKS += OEM7_INSTALL_TARGET_CMDS
KUBOS_NOVATEL_OEM7_POST_INSTALL_TARGET_HOOKS += OEM7_INSTALL_INIT_SYSV

define OEM7_BUILD_CMDS
	cd $(KUBOS_DIR) && \
	PATH=$(PATH):~/.cargo/bin && \
	$(KUBOS_CARGO_CROSS_ENV) cargo build --package novatel-oem7-service --target $(CARGO_TARGET) --release
endef

define OEM7_INSTALL_STAGING_CMDS
	echo '[novatel-oem7-service]' > $(KUBOS_CONFIG_FRAGMENT_DIR)/novatel-oem7-service
	echo 'bus = ${BR2_KUBOS_NOVATEL_OEM7_BUS}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/novatel-oem7-service
	echo -e 'baud = ${BR2_KUBOS_NOVATEL_OEM7_BAUD}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/novatel-oem7-service
	echo '[novatel-oem7-service.addr]' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/novatel-oem7-service
	echo 'ip = ${BR2_KUBOS_NOVATEL_OEM7_IP}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/novatel-oem7-service
	echo -e 'port = ${BR2_KUBOS_NOVATEL_OEM7_PORT}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/novatel-oem7-service
endef

define OEM7_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/sbin
	PATH=$(PATH):~/.cargo/bin:$(HOST_DIR)/bin && \
	$(TARGET_STRIP) $(KUBOS_CARGO_OUTPUT_DIR)/novatel-oem7-service
	$(INSTALL) -D -m 0755 $(KUBOS_CARGO_OUTPUT_DIR)/novatel-oem7-service \
		$(TARGET_DIR)/usr/sbin

	echo 'CHECK PROCESS kubos-novatel-oem7 PIDFILE /var/run/novatel-oem7-service.pid' > $(TARGET_DIR)/etc/monit.d/kubos-novatel-oem7.cfg
	echo '	START PROGRAM = "/etc/init.d/S${BR2_KUBOS_NOVATEL_OEM7_INIT_LVL}kubos-novatel-oem7 start"' >> $(TARGET_DIR)/etc/monit.d/kubos-novatel-oem7.cfg
	echo '	STOP PROGRAM = "/etc/init.d/S${BR2_KUBOS_NOVATEL_OEM7_INIT_LVL}kubos-novatel-oem7 stop"' >> $(TARGET_DIR)/etc/monit.d/kubos-novatel-oem7.cfg
	echo '	IF FAILED PORT ${BR2_KUBOS_NOVATEL_OEM7_PORT} THEN restart' >> $(TARGET_DIR)/etc/monit.d/kubos-novatel-oem7.cfg
	echo '	IF ${BR2_KUBOS_NOVATEL_OEM7_RESTART_COUNT} RESTARTS WITHIN ${BR2_KUBOS_NOVATEL_OEM7_RESTART_CYCLES} CYCLES THEN EXEC "/sbin/reboot"' \
	>> $(TARGET_DIR)/etc/monit.d/kubos-novatel-oem7.cfg
endef

define OEM7_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/package/kubos/kubos-novatel-oem7/kubos-novatel-oem7 \
		$(TARGET_DIR)/etc/init.d/S$(BR2_KUBOS_NOVATEL_OEM7_INIT_LVL)kubos-novatel-oem7
endef

kubos-novatel-oem7-cargoclean: kubos-novatel-oem7-dirclean
	cd $(KUBOS_DIR) && \
	PATH=$(PATH):~/.cargo/bin && \
	cargo clean --package novatel-oem7-service

$(eval $(virtual-package))