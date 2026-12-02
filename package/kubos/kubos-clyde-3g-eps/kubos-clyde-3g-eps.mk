###############################################
#
# Kubos ClydeSpace 3G EPS Service
#
###############################################

KUBOS_CLYDE_3G_EPS_POST_BUILD_HOOKS += CLYDE_3G_EPS_BUILD_CMDS
KUBOS_CLYDE_3G_EPS_INSTALL_STAGING = YES
KUBOS_CLYDE_3G_EPS_POST_INSTALL_STAGING_HOOKS += CLYDE_3G_EPS_INSTALL_STAGING_CMDS
KUBOS_CLYDE_3G_EPS_POST_INSTALL_TARGET_HOOKS += CLYDE_3G_EPS_INSTALL_TARGET_CMDS
KUBOS_CLYDE_3G_EPS_POST_INSTALL_TARGET_HOOKS += CLYDE_3G_EPS_INSTALL_INIT_SYSV

define CLYDE_3G_EPS_BUILD_CMDS
	cd $(KUBOS_SOURCE_DIR)/services/clyde-3g-eps-service && \
	PATH=$(PATH):~/.cargo/bin && \
	CC=$(TARGET_CC) RUSTFLAGS="-Clinker=$(TARGET_CC)" cargo build --package clyde-3g-eps-service --target $(CARGO_TARGET) --release
endef

# Generate the config settings for the service and add them to a fragment file
define CLYDE_3G_EPS_INSTALL_STAGING_CMDS
	echo '[clyde-3g-eps-service.addr]' > $(KUBOS_CONFIG_FRAGMENT_DIR)/clyde-3g-eps-service
	echo 'ip = ${BR2_KUBOS_CLYDE_3G_EPS_IP}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/clyde-3g-eps-service
	echo -e 'port = ${BR2_KUBOS_CLYDE_3G_EPS_PORT}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/clyde-3g-eps-service
	echo '[clyde-3g-eps-service]' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/clyde-3g-eps-service
	echo 'bus = ${BR2_KUBOS_CLYDE_3G_EPS_BUS}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/clyde-3g-eps-service
	echo 'eps_address = 43' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/clyde-3g-eps-service
	echo -e 'battery_address = 42\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/clyde-3g-eps-service
endef

# Install the application into the rootfs file system
define CLYDE_3G_EPS_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/sbin
	PATH=$(PATH):~/.cargo/bin:$(HOST_DIR)/bin && \
	$(TARGET_STRIP) $(KUBOS_CARGO_OUTPUT_DIR)/clyde-3g-eps-service
	$(INSTALL) -D -m 0755 $(KUBOS_CARGO_OUTPUT_DIR)/clyde-3g-eps-service \
		$(TARGET_DIR)/usr/sbin
		
	echo 'CHECK PROCESS kubos-clyde-3g-eps PIDFILE /var/run/clyde-3g-eps-service.pid' > $(TARGET_DIR)/etc/monit.d/kubos-clyde-3g-eps.cfg
	echo '	START PROGRAM = "/etc/init.d/S${BR2_KUBOS_CLYDE_3G_EPS_INIT_LVL}kubos-clyde-3g-eps start"' >> $(TARGET_DIR)/etc/monit.d/kubos-clyde-3g-eps.cfg 
	echo '	STOP PROGRAM = "/etc/init.d/S${BR2_KUBOS_CLYDE_3G_EPS_INIT_LVL}kubos-clyde-3g-eps stop"' >> $(TARGET_DIR)/etc/monit.d/kubos-clyde-3g-eps.cfg
	echo '	IF FAILED PORT ${BR2_KUBOS_CLYDE_3G_EPS_PORT} THEN restart' >> $(TARGET_DIR)/etc/monit.d/kubos-clyde-3g-eps.cfg
	echo '	IF ${BR2_KUBOS_CLYDE_3G_EPS_RESTART_COUNT} RESTART WITHIN ${BR2_KUBOS_CLYDE_3G_EPS_RESTART_CYCLES} CYCLES THEN REBOOT' \
	>> $(TARGET_DIR)/etc/monit.d/kubos-clyde-3g-eps.cfg 
endef

# Install the init script
define CLYDE_3G_EPS_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/package/kubos/kubos-clyde-3g-eps/kubos-clyde-3g-eps \
		$(TARGET_DIR)/etc/init.d/S$(BR2_KUBOS_CLYDE_3G_EPS_INIT_LVL)kubos-clyde-3g-eps
endef

kubos-clyde-3g-eps-cargoclean: kubos-clyde-3g-eps-dirclean
	cd $(KUBOS_SOURCE_DIR)/services/clyde-3g-eps-service && \
	PATH=$(PATH):~/.cargo/bin && \
	cargo clean

$(eval $(virtual-package))