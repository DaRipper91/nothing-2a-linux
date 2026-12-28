/* Preloaded into the compositor (Sway, Wayfire or GNOME Shell). */
#include <stdint.h>
#include <stdlib.h>
struct gbm_bo;
int gbm_bo_get_fd(struct gbm_bo *bo);

/* wlroots needs this (Mesa 21.1); libmali g13p0 lacks it. The buffers have one plane. */
int gbm_bo_get_fd_for_plane(struct gbm_bo *bo, int plane)
{
    return plane == 0 ? gbm_bo_get_fd(bo) : -1;
}

/* mutter needs this (Mesa 21.3). Same call as the older one, plus usage flags. */
struct gbm_device;
struct gbm_bo *gbm_bo_create(struct gbm_device *, uint32_t, uint32_t, uint32_t, uint32_t);
struct gbm_bo *gbm_bo_create_with_modifiers(struct gbm_device *, uint32_t, uint32_t, uint32_t,
                                            const uint64_t *, unsigned int);
struct gbm_bo *gbm_bo_create_with_modifiers2(struct gbm_device *dev, uint32_t w, uint32_t h,
    uint32_t format, const uint64_t *mods, unsigned int count, uint32_t flags)
{
    if (mods && count) return gbm_bo_create_with_modifiers(dev, w, h, format, mods, count);
    return gbm_bo_create(dev, w, h, format, flags);
}

/* Sway has its libraries by now. Programs it starts must not get the override. */
__attribute__((constructor)) static void keep_to_sway(void)
{
    unsetenv("LD_PRELOAD");
    unsetenv("LD_LIBRARY_PATH");
}
