# Changes on top of Nothing's kernel source

Source: https://github.com/NothingOSS/android_kernel_5.15_nothing_mt6886 (branch `mt6886/Pacman/t`, base `c09392da48d41a814258665c617249fa765ab222`).
These patches are a record of kernel-source changes and are behind the current kit: they lack the four display modules in `modules.load` and `CONFIG_MODULE_SIG_KEY`, and `pacman.config` also differs in `DEVTMPFS_MOUNT` and `FRAMEBUFFER_CONSOLE`. `10-prepare-kernel.sh` does not apply them; it uses `../debian` and `../droidian`. Apply with `git am`. A complete rebuild from the current directory layout has not been verified; the tested `vendor_boot` had four display modules appended manually. See [device notes](../../../droidian/docs/DEVICE_NOTES.md).
