###############################################
#
# Kubos Application Service
#
###############################################

KUBOS_CORE_SCHEDULER_POST_BUILD_HOOKS += SCHEDULER_BUILD_CMDS
KUBOS_CORE_SCHEDULER_INSTALL_STAGING = YES
KUBOS_CORE_SCHEDULER_POST_INSTALL_STAGING_HOOKS += SCHEDULER_INSTALL_STAGING_CMDS
KUBOS_CORE_SCHEDULER_POST_INSTALL_TARGET_HOOKS += SCHEDULER_INSTALL_TARGET_CMDS
KUBOS_CORE_SCHEDULER_POST_INSTALL_TARGET_HOOKS += SCHEDULER_INSTALL_INIT_SYSV

define SCHEDULER_BUILD_CMDS
	cd $(KUBOS_SOURCE_DIR)/services/scheduler-service && \
	PATH=$(PATH):~/.cargo/bin && \
	PKG_CONFIG_ALLOW_CROSS=1 CC=$(TARGET_CC) RUSTFLAGS="-Clinker=$(TARGET_CC)" cargo build --package scheduler-service --target $(CARGO_TARGET) --release
endef

# Generate the config settings for the service and add them to a fragment file
define SCHEDULER_INSTALL_STAGING_CMDS
	echo '[scheduler-service.addr]' > $(KUBOS_CONFIG_FRAGMENT_DIR)/scheduler-service
	echo 'ip = ${BR2_KUBOS_CORE_SCHEDULER_IP}' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/scheduler-service
	echo -e 'port = ${BR2_KUBOS_CORE_SCHEDULER_PORT}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/scheduler-service
	echo '[scheduler-service]' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/scheduler-service
	echo -e 'schedules_dir = ${BR2_KUBOS_CORE_SCHEDULER_REGISTRY}\n' >> $(KUBOS_CONFIG_FRAGMENT_DIR)/scheduler-service
endef

# Install the application into the rootfs file system
define SCHEDULER_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/sbin
	PATH=$(PATH):~/.cargo/bin:$(HOST_DIR)/bin && \
	$(TARGET_STRIP) $(KUBOS_CARGO_OUTPUT_DIR)/scheduler-service
	$(INSTALL) -D -m 0755 $(KUBOS_CARGO_OUTPUT_DIR)/scheduler-service \
		$(TARGET_DIR)/usr/sbin

	echo 'CHECK PROCESS scheduler-service PIDFILE /var/run/scheduler-service.pid' > $(TARGET_DIR)/etc/monit.d/scheduler-service.cfg
	echo '	START PROGRAM = "/etc/init.d/S${BR2_KUBOS_CORE_SCHEDULER_INIT_LVL}kubos-core-scheduler start"' >> $(TARGET_DIR)/etc/monit.d/scheduler-service.cfg 
	echo '	STOP PROGRAM = "/etc/init.d/S${BR2_KUBOS_CORE_SCHEDULER_INIT_LVL}kubos-core-scheduler stop"' >> $(TARGET_DIR)/etc/monit.d/scheduler-service.cfg
	echo '	IF FAILED PORT ${BR2_KUBOS_CORE_SCHEDULER_PORT} THEN restart' >> $(TARGET_DIR)/etc/monit.d/scheduler-service.cfg
	echo '	IF ${BR2_KUBOS_CORE_SCHEDULER_RESTART_COUNT} RESTART WITHIN ${BR2_KUBOS_CORE_SCHEDULER_RESTART_CYCLES} CYCLES THEN REBOOT' \
	>> $(TARGET_DIR)/etc/monit.d/scheduler-service.cfg  
endef

# Install the init script
define SCHEDULER_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_KUBOS_LINUX_PATH)/package/kubos/kubos-core/kubos-core-scheduler/kubos-core-scheduler \
		$(TARGET_DIR)/etc/init.d/S$(BR2_KUBOS_CORE_SCHEDULER_INIT_LVL)kubos-core-scheduler
endef

kubos-core-scheduler-cargoclean: kubos-core-scheduler-service-dirclean
	cd $(KUBOS_SOURCE_DIR)/services/scheduler-service && \
	PATH=$(PATH):~/.cargo/bin && \
	cargo clean

$(eval $(virtual-package))