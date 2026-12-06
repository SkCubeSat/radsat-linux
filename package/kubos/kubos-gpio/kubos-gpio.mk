###############################################
#
# RADSAT GPIO Service (read-only)
#
###############################################

KUBOS_GPIO_POST_BUILD_HOOKS += GPIO_BUILD_CMDS
KUBOS_GPIO_INSTALL_STAGING = YES
KUBOS_GPIO_POST_INSTALL_STAGING_HOOKS += GPIO_INSTALL_STAGING_CMDS
KUBOS_GPIO_POST_INSTALL_TARGET_HOOKS += GPIO_INSTALL_TARGET_CMDS
KUBOS_GPIO_POST_INSTALL_TARGET_HOOKS += GPIO_INSTALL_INIT_SYSV

define GPIO_BUILD_CMDS
	cd $(KUBOS_DIR) && \
	PATH=$(PATH):~/.cargo/bin && \
	$(KUBOS_CARGO_CROSS_ENV) cargo build --package gpio-service --target $(CARGO_TARGET) --release
endef

# Pin table lives in private kubos-config.toml. Only emit a tiny addr stub when
# building without a full flight config (should not happen for RADSAT images).
define GPIO_INSTALL_STAGING_CMDS
	if [ -f $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/local/kubos-config.toml ]; then \
		echo "kubos-gpio: using local/kubos-config.toml (no gpio fragment)"; \
	else \
		echo '[gpio-service.addr]' > $(KUBOS_CONFIG_FRAGMENT_DIR)/gpio-service; \
		echo 'ip = ${BR2_KUBOS_GPIO_IP}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/gpio-service; \
		echo -e 'port = ${BR2_KUBOS_GPIO_PORT}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/gpio-service; \
	fi
endef

define GPIO_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/sbin
	PATH=$(PATH):~/.cargo/bin:$(HOST_DIR)/bin && \
	$(TARGET_STRIP) $(KUBOS_CARGO_OUTPUT_DIR)/gpio-service
	$(INSTALL) -D -m 0755 $(KUBOS_CARGO_OUTPUT_DIR)/gpio-service \
		$(TARGET_DIR)/usr/sbin
	# Read-only CLI (Software gpio-service/scripts/gpio); overlay copy is fallback.
	if [ -f $(KUBOS_DIR)/services/hardware-services/gpio-service/scripts/gpio ]; then \
		$(INSTALL) -D -m 0755 $(KUBOS_DIR)/services/hardware-services/gpio-service/scripts/gpio \
			$(TARGET_DIR)/usr/sbin/gpio; \
	elif [ -f $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/board/kubos/beaglebone-black/overlay/usr/sbin/gpio ]; then \
		$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/board/kubos/beaglebone-black/overlay/usr/sbin/gpio \
			$(TARGET_DIR)/usr/sbin/gpio; \
	fi; \
	if [ -f $(TARGET_DIR)/usr/sbin/gpio ]; then \
		sed -i 's/\r$$//' $(TARGET_DIR)/usr/sbin/gpio; \
	fi

	echo 'CHECK PROCESS kubos-gpio PIDFILE /var/run/gpio-service.pid' > $(TARGET_DIR)/etc/monit.d/kubos-gpio.cfg
	echo '	START PROGRAM = "/etc/init.d/S${BR2_KUBOS_GPIO_INIT_LVL}kubos-gpio start"' >> $(TARGET_DIR)/etc/monit.d/kubos-gpio.cfg
	echo '	STOP PROGRAM = "/etc/init.d/S${BR2_KUBOS_GPIO_INIT_LVL}kubos-gpio stop"' >> $(TARGET_DIR)/etc/monit.d/kubos-gpio.cfg
	echo '	IF FAILED PORT ${BR2_KUBOS_GPIO_PORT} THEN restart' >> $(TARGET_DIR)/etc/monit.d/kubos-gpio.cfg
	echo '	IF ${BR2_KUBOS_GPIO_RESTART_COUNT} RESTARTS WITHIN ${BR2_KUBOS_GPIO_RESTART_CYCLES} CYCLES THEN EXEC "/sbin/reboot"' \
	>> $(TARGET_DIR)/etc/monit.d/kubos-gpio.cfg
endef

define GPIO_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/package/kubos/kubos-gpio/kubos-gpio \
		$(TARGET_DIR)/etc/init.d/S$(BR2_KUBOS_GPIO_INIT_LVL)kubos-gpio
endef

kubos-gpio-cargoclean: kubos-gpio-dirclean
	cd $(KUBOS_DIR) && \
	PATH=$(PATH):~/.cargo/bin && \
	cargo clean --package gpio-service

$(eval $(virtual-package))