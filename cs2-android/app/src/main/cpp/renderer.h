// Минимальный рендер на Vulkan 1.1. Поверхность создаёт вызывающий код (Android или тест на ПК).
#pragma once
#include <vulkan/vulkan.h>
#include <array>
#include <functional>
#include <string>
#include <vector>
#include "game.h"

struct FrameStats {
    float fps = 0, avgMs = 0, low1Fps = 0, maxMs = 0, cpuMs = 0, gpuMs = -1;   // gpuMs < 0: таймеры недоступны
    uint32_t width = 0, height = 0, draws = 0, triangles = 0;
    std::string device, presentMode;
};

class Renderer {
public:
    using SurfaceFn = std::function<VkResult(VkInstance, VkSurfaceKHR*)>;
    struct Options {
        const char* surfaceExtension;
        SurfaceFn createSurface;
        bool validation = false, allowCapture = false;
    };
    ~Renderer() { shutdown(); }
    bool init(const Options&, Game&);
    bool frame(Game&, float dt);                 // false: неустранимая ошибка, см. error()
    void shutdown();
    void setStress(int instances) { wantStress_ = instances; }
    void setVsync(bool on) { wantVsync_ = on; }
    void captureNext(std::vector<uint8_t>* rgba) { capture_ = rgba; }
    const std::string& error() const { return error_; }
    const FrameStats& stats() const { return stats_; }
    int validationErrors() const { return validationErrors_; }

private:
    static constexpr int kFrames = 2;
    struct Buffer { VkBuffer buf = VK_NULL_HANDLE; VkDeviceMemory mem = VK_NULL_HANDLE; };
    struct Frame { VkCommandPool pool{}; VkCommandBuffer cmd{}; VkSemaphore acquired{}; VkFence fence{}; VkQueryPool query{}; bool queried = false; };
    bool ok(VkResult r, const char* what);
    bool fail(const std::string& why);
    bool createSwapchain();
    void destroySwapchain();
    bool createPipeline();
    bool uploadInstances(const std::vector<Instance>&, Buffer&);
    void destroy(Buffer&);
    int memoryType(uint32_t bits, VkMemoryPropertyFlags flags) const;
    void accountFrame(float dt, float cpuMs);
    static VKAPI_ATTR VkBool32 VKAPI_CALL onValidation(VkDebugUtilsMessageSeverityFlagBitsEXT, VkDebugUtilsMessageTypeFlagsEXT,
                                                       const VkDebugUtilsMessengerCallbackDataEXT*, void*);
    std::string error_;
    FrameStats stats_;
    int validationErrors_ = 0;
    bool allowCapture_ = false, wantVsync_ = true, vsync_ = true, dirty_ = false;
    int wantStress_ = 0, stress_ = 0;
    std::vector<uint8_t>* capture_ = nullptr;
    VkInstance inst_{}; VkDebugUtilsMessengerEXT dbg_{}; VkSurfaceKHR surf_{};
    VkPhysicalDevice pd_{}; VkPhysicalDeviceMemoryProperties memProps_{}; float tsPeriod_ = 0; uint64_t tsMask_ = 0;
    VkDevice dev_{}; uint32_t qf_ = 0; VkQueue queue_{};
    VkSwapchainKHR swap_{}; VkSurfaceFormatKHR fmt_{}; VkFormat depthFmt_{}; VkExtent2D logical_{}, image_{};
    VkSurfaceTransformFlagBitsKHR transform_ = VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR;
    std::vector<VkImage> images_; std::vector<VkImageView> views_; std::vector<VkFramebuffer> fbs_; std::vector<VkSemaphore> rendered_;
    VkImage depth_{}; VkDeviceMemory depthMem_{}; VkImageView depthView_{};
    VkRenderPass rp_{}; VkPipelineLayout layout_{}; VkPipeline pipe_{};
    Buffer arenaBuf_, stressBuf_; uint32_t arenaCount_ = 0, stressCount_ = 0;
    std::array<Frame, kFrames> frames_; int cur_ = 0;
    std::vector<float> window_; float windowTime_ = 0, cpuSum_ = 0, gpuSum_ = 0; int gpuN_ = 0;
};
