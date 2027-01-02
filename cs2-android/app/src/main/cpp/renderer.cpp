#include "renderer.h"
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstring>
#include "log.h"
#include "scene_frag.h"
#include "scene_vert.h"

namespace {
struct Push { Mat4 vp; float camTime[4]; };
constexpr uint32_t kInstancesPerDraw = 4;   // нагрузка дробится на много вызовов отрисовки, как в настоящей игре

// Экран телефона повёрнут относительно «родной» ориентации: поворачиваем сами, чтобы композитор этого не делал.
Mat4 preRotate(const Mat4& a, VkSurfaceTransformFlagBitsKHR t) {
    float c = 1, s = 0;
    if (t == VK_SURFACE_TRANSFORM_ROTATE_90_BIT_KHR) { c = 0; s = 1; }
    else if (t == VK_SURFACE_TRANSFORM_ROTATE_180_BIT_KHR) c = -1;
    else if (t == VK_SURFACE_TRANSFORM_ROTATE_270_BIT_KHR) { c = 0; s = -1; }
    Mat4 r = a;
    for (int i = 0; i < 4; i++) {
        float x = a.m[i * 4], y = a.m[i * 4 + 1];
        r.m[i * 4] = c * x - s * y; r.m[i * 4 + 1] = s * x + c * y;
    }
    return r;
}
bool sideways(VkSurfaceTransformFlagBitsKHR t) {
    return t == VK_SURFACE_TRANSFORM_ROTATE_90_BIT_KHR || t == VK_SURFACE_TRANSFORM_ROTATE_270_BIT_KHR;
}
bool hasLayer(const char* name) {
    uint32_t n = 0; vkEnumerateInstanceLayerProperties(&n, nullptr);
    std::vector<VkLayerProperties> v(n); vkEnumerateInstanceLayerProperties(&n, v.data());
    return std::any_of(v.begin(), v.end(), [&](auto& l) { return !strcmp(l.layerName, name); });
}
}

bool Renderer::fail(const std::string& why) { error_ = why; LOGE("%s", why.c_str()); return false; }
bool Renderer::ok(VkResult r, const char* what) {
    return r == VK_SUCCESS || fail(std::string(what) + ": VkResult " + std::to_string(r));
}

VkBool32 Renderer::onValidation(VkDebugUtilsMessageSeverityFlagBitsEXT sev, VkDebugUtilsMessageTypeFlagsEXT,
                                const VkDebugUtilsMessengerCallbackDataEXT* d, void* self) {
    if (sev >= VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT) static_cast<Renderer*>(self)->validationErrors_++;
    LOGE("validation: %s", d->pMessage);
    return VK_FALSE;
}

int Renderer::memoryType(uint32_t bits, VkMemoryPropertyFlags f) const {
    for (uint32_t i = 0; i < memProps_.memoryTypeCount; i++)
        if ((bits >> i & 1) && (memProps_.memoryTypes[i].propertyFlags & f) == f) return (int)i;
    return -1;
}

bool Renderer::init(const Options& o, Game& game) {
    allowCapture_ = o.allowCapture;
    std::vector<const char*> exts{VK_KHR_SURFACE_EXTENSION_NAME, o.surfaceExtension}, layers;
    bool validate = o.validation && hasLayer("VK_LAYER_KHRONOS_validation");
    if (o.validation && !validate) LOGE("слой валидации не найден");
    if (validate) { layers.push_back("VK_LAYER_KHRONOS_validation"); exts.push_back(VK_EXT_DEBUG_UTILS_EXTENSION_NAME); }
    VkApplicationInfo app{VK_STRUCTURE_TYPE_APPLICATION_INFO};
    app.pApplicationName = "source2lab"; app.apiVersion = VK_API_VERSION_1_1;
    VkInstanceCreateInfo ici{VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO};
    ici.pApplicationInfo = &app;
    ici.enabledExtensionCount = (uint32_t)exts.size(); ici.ppEnabledExtensionNames = exts.data();
    ici.enabledLayerCount = (uint32_t)layers.size(); ici.ppEnabledLayerNames = layers.data();
    if (!ok(vkCreateInstance(&ici, nullptr, &inst_), "vkCreateInstance")) return false;
    if (validate) {
        VkDebugUtilsMessengerCreateInfoEXT d{VK_STRUCTURE_TYPE_DEBUG_UTILS_MESSENGER_CREATE_INFO_EXT};
        d.messageSeverity = VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT | VK_DEBUG_UTILS_MESSAGE_SEVERITY_WARNING_BIT_EXT;
        d.messageType = VK_DEBUG_UTILS_MESSAGE_TYPE_VALIDATION_BIT_EXT | VK_DEBUG_UTILS_MESSAGE_TYPE_GENERAL_BIT_EXT;
        d.pfnUserCallback = onValidation; d.pUserData = this;
        auto fn = (PFN_vkCreateDebugUtilsMessengerEXT)vkGetInstanceProcAddr(inst_, "vkCreateDebugUtilsMessengerEXT");
        if (fn) fn(inst_, &d, nullptr, &dbg_);
    }
    if (!ok(o.createSurface(inst_, &surf_), "создание поверхности")) return false;

    uint32_t n = 0; vkEnumeratePhysicalDevices(inst_, &n, nullptr);
    std::vector<VkPhysicalDevice> pds(n); vkEnumeratePhysicalDevices(inst_, &n, pds.data());
    uint32_t tsBits = 0;
    for (auto pd : pds) {
        VkPhysicalDeviceProperties p; vkGetPhysicalDeviceProperties(pd, &p);
        if (p.apiVersion < VK_API_VERSION_1_1) continue;
        uint32_t qn = 0; vkGetPhysicalDeviceQueueFamilyProperties(pd, &qn, nullptr);
        std::vector<VkQueueFamilyProperties> q(qn); vkGetPhysicalDeviceQueueFamilyProperties(pd, &qn, q.data());
        for (uint32_t i = 0; i < qn && !pd_; i++) {
            VkBool32 present = VK_FALSE; vkGetPhysicalDeviceSurfaceSupportKHR(pd, i, surf_, &present);
            if (present && (q[i].queueFlags & VK_QUEUE_GRAPHICS_BIT)) {
                pd_ = pd; qf_ = i; tsBits = q[i].timestampValidBits; tsPeriod_ = p.limits.timestampPeriod; stats_.device = p.deviceName;
            }
        }
        if (pd_) break;
    }
    if (!pd_) return fail("нет GPU с Vulkan 1.1 и выводом на экран");
    tsMask_ = tsBits >= 64 ? ~0ull : (1ull << tsBits) - 1;
    vkGetPhysicalDeviceMemoryProperties(pd_, &memProps_);

    float prio = 1;
    VkDeviceQueueCreateInfo qci{VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO};
    qci.queueFamilyIndex = qf_; qci.queueCount = 1; qci.pQueuePriorities = &prio;
    const char* dexts[] = {VK_KHR_SWAPCHAIN_EXTENSION_NAME};
    VkDeviceCreateInfo dci{VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO};
    dci.queueCreateInfoCount = 1; dci.pQueueCreateInfos = &qci; dci.enabledExtensionCount = 1; dci.ppEnabledExtensionNames = dexts;
    if (!ok(vkCreateDevice(pd_, &dci, nullptr, &dev_), "vkCreateDevice")) return false;
    vkGetDeviceQueue(dev_, qf_, 0, &queue_);

    n = 0; vkGetPhysicalDeviceSurfaceFormatsKHR(pd_, surf_, &n, nullptr);
    std::vector<VkSurfaceFormatKHR> fmts(n); vkGetPhysicalDeviceSurfaceFormatsKHR(pd_, surf_, &n, fmts.data());
    if (fmts.empty()) return fail("нет форматов поверхности");
    fmt_ = fmts[0];
    for (auto& f : fmts) if (f.format == VK_FORMAT_R8G8B8A8_UNORM && f.colorSpace == VK_COLOR_SPACE_SRGB_NONLINEAR_KHR) fmt_ = f;
    depthFmt_ = VK_FORMAT_D16_UNORM;   // D16 обязан поддерживаться всегда
    for (VkFormat f : {VK_FORMAT_D32_SFLOAT, VK_FORMAT_X8_D24_UNORM_PACK32}) {
        VkFormatProperties p; vkGetPhysicalDeviceFormatProperties(pd_, f, &p);
        if (p.optimalTilingFeatures & VK_FORMAT_FEATURE_DEPTH_STENCIL_ATTACHMENT_BIT) { depthFmt_ = f; break; }
    }

    VkAttachmentDescription at[2]{};
    at[0].format = fmt_.format; at[0].samples = VK_SAMPLE_COUNT_1_BIT;
    at[0].loadOp = VK_ATTACHMENT_LOAD_OP_CLEAR; at[0].storeOp = VK_ATTACHMENT_STORE_OP_STORE;
    at[0].stencilLoadOp = VK_ATTACHMENT_LOAD_OP_DONT_CARE; at[0].stencilStoreOp = VK_ATTACHMENT_STORE_OP_DONT_CARE;
    at[0].finalLayout = VK_IMAGE_LAYOUT_PRESENT_SRC_KHR;
    at[1] = at[0]; at[1].format = depthFmt_; at[1].storeOp = VK_ATTACHMENT_STORE_OP_DONT_CARE;
    at[1].finalLayout = VK_IMAGE_LAYOUT_DEPTH_STENCIL_ATTACHMENT_OPTIMAL;
    VkAttachmentReference cr{0, VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL}, dr{1, VK_IMAGE_LAYOUT_DEPTH_STENCIL_ATTACHMENT_OPTIMAL};
    VkSubpassDescription sp{}; sp.colorAttachmentCount = 1; sp.pColorAttachments = &cr; sp.pDepthStencilAttachment = &dr;
    VkSubpassDependency dep{}; dep.srcSubpass = VK_SUBPASS_EXTERNAL;
    dep.srcStageMask = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT | VK_PIPELINE_STAGE_LATE_FRAGMENT_TESTS_BIT;
    dep.srcAccessMask = VK_ACCESS_DEPTH_STENCIL_ATTACHMENT_WRITE_BIT;
    dep.dstStageMask = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT | VK_PIPELINE_STAGE_EARLY_FRAGMENT_TESTS_BIT;
    dep.dstAccessMask = VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT | VK_ACCESS_DEPTH_STENCIL_ATTACHMENT_READ_BIT | VK_ACCESS_DEPTH_STENCIL_ATTACHMENT_WRITE_BIT;
    VkRenderPassCreateInfo rci{VK_STRUCTURE_TYPE_RENDER_PASS_CREATE_INFO};
    rci.attachmentCount = 2; rci.pAttachments = at; rci.subpassCount = 1; rci.pSubpasses = &sp; rci.dependencyCount = 1; rci.pDependencies = &dep;
    if (!ok(vkCreateRenderPass(dev_, &rci, nullptr, &rp_), "vkCreateRenderPass")) return false;

    for (auto& f : frames_) {
        VkCommandPoolCreateInfo pci{VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO}; pci.queueFamilyIndex = qf_;
        VkSemaphoreCreateInfo sci{VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO};
        VkFenceCreateInfo fci{VK_STRUCTURE_TYPE_FENCE_CREATE_INFO}; fci.flags = VK_FENCE_CREATE_SIGNALED_BIT;
        if (!ok(vkCreateCommandPool(dev_, &pci, nullptr, &f.pool), "vkCreateCommandPool")) return false;
        VkCommandBufferAllocateInfo ai{VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO};
        ai.commandPool = f.pool; ai.level = VK_COMMAND_BUFFER_LEVEL_PRIMARY; ai.commandBufferCount = 1;
        if (!ok(vkAllocateCommandBuffers(dev_, &ai, &f.cmd), "vkAllocateCommandBuffers") ||
            !ok(vkCreateSemaphore(dev_, &sci, nullptr, &f.acquired), "vkCreateSemaphore") ||
            !ok(vkCreateFence(dev_, &fci, nullptr, &f.fence), "vkCreateFence")) return false;
        if (tsBits && tsPeriod_ > 0) {
            VkQueryPoolCreateInfo q{VK_STRUCTURE_TYPE_QUERY_POOL_CREATE_INFO}; q.queryType = VK_QUERY_TYPE_TIMESTAMP; q.queryCount = 2;
            if (!ok(vkCreateQueryPool(dev_, &q, nullptr, &f.query), "vkCreateQueryPool")) return false;
        }
    }
    arenaCount_ = (uint32_t)game.arena().size();
    vsync_ = wantVsync_;
    return uploadInstances(game.arena(), arenaBuf_) && createPipeline() && createSwapchain();
}

bool Renderer::uploadInstances(const std::vector<Instance>& v, Buffer& b) {
    // На телефонах память общая для CPU и GPU, поэтому промежуточный буфер не нужен.
    VkBufferCreateInfo bci{VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO};
    bci.size = v.size() * sizeof(Instance); bci.usage = VK_BUFFER_USAGE_VERTEX_BUFFER_BIT;
    if (!ok(vkCreateBuffer(dev_, &bci, nullptr, &b.buf), "vkCreateBuffer")) return false;
    VkMemoryRequirements mr; vkGetBufferMemoryRequirements(dev_, b.buf, &mr);
    const VkMemoryPropertyFlags host = VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | VK_MEMORY_PROPERTY_HOST_COHERENT_BIT;
    int t = memoryType(mr.memoryTypeBits, host | VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT);
    if (t < 0) t = memoryType(mr.memoryTypeBits, host);
    if (t < 0) return fail("нет подходящей памяти для буфера");
    VkMemoryAllocateInfo mai{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO}; mai.allocationSize = mr.size; mai.memoryTypeIndex = (uint32_t)t;
    void* p;
    if (!ok(vkAllocateMemory(dev_, &mai, nullptr, &b.mem), "vkAllocateMemory") ||
        !ok(vkBindBufferMemory(dev_, b.buf, b.mem, 0), "vkBindBufferMemory") ||
        !ok(vkMapMemory(dev_, b.mem, 0, VK_WHOLE_SIZE, 0, &p), "vkMapMemory")) return false;
    memcpy(p, v.data(), v.size() * sizeof(Instance));
    vkUnmapMemory(dev_, b.mem);
    return true;
}
void Renderer::destroy(Buffer& b) {
    vkDestroyBuffer(dev_, b.buf, nullptr); vkFreeMemory(dev_, b.mem, nullptr); b = {};
}

bool Renderer::createPipeline() {
    VkPushConstantRange pr{VK_SHADER_STAGE_VERTEX_BIT | VK_SHADER_STAGE_FRAGMENT_BIT, 0, sizeof(Push)};
    VkPipelineLayoutCreateInfo lci{VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO}; lci.pushConstantRangeCount = 1; lci.pPushConstantRanges = &pr;
    if (!ok(vkCreatePipelineLayout(dev_, &lci, nullptr, &layout_), "vkCreatePipelineLayout")) return false;
    VkShaderModule mods[2]{};
    VkShaderModuleCreateInfo mi{VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO};
    mi.codeSize = sizeof(kSceneVert); mi.pCode = kSceneVert;
    if (!ok(vkCreateShaderModule(dev_, &mi, nullptr, &mods[0]), "вершинный шейдер")) return false;
    mi.codeSize = sizeof(kSceneFrag); mi.pCode = kSceneFrag;
    if (!ok(vkCreateShaderModule(dev_, &mi, nullptr, &mods[1]), "фрагментный шейдер")) { vkDestroyShaderModule(dev_, mods[0], nullptr); return false; }
    VkPipelineShaderStageCreateInfo st[2]{};
    for (int i = 0; i < 2; i++) {
        st[i].sType = VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO; st[i].module = mods[i]; st[i].pName = "main";
        st[i].stage = i ? VK_SHADER_STAGE_FRAGMENT_BIT : VK_SHADER_STAGE_VERTEX_BIT;
    }
    VkVertexInputBindingDescription vb{0, sizeof(Instance), VK_VERTEX_INPUT_RATE_INSTANCE};
    VkVertexInputAttributeDescription va[3] = {{0, 0, VK_FORMAT_R32G32B32A32_SFLOAT, 0}, {1, 0, VK_FORMAT_R32G32B32A32_SFLOAT, 16}, {2, 0, VK_FORMAT_R32G32B32A32_SFLOAT, 32}};
    VkPipelineVertexInputStateCreateInfo vi{VK_STRUCTURE_TYPE_PIPELINE_VERTEX_INPUT_STATE_CREATE_INFO};
    vi.vertexBindingDescriptionCount = 1; vi.pVertexBindingDescriptions = &vb; vi.vertexAttributeDescriptionCount = 3; vi.pVertexAttributeDescriptions = va;
    VkPipelineInputAssemblyStateCreateInfo ia{VK_STRUCTURE_TYPE_PIPELINE_INPUT_ASSEMBLY_STATE_CREATE_INFO}; ia.topology = VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST;
    VkPipelineViewportStateCreateInfo vp{VK_STRUCTURE_TYPE_PIPELINE_VIEWPORT_STATE_CREATE_INFO}; vp.viewportCount = vp.scissorCount = 1;
    VkPipelineRasterizationStateCreateInfo rs{VK_STRUCTURE_TYPE_PIPELINE_RASTERIZATION_STATE_CREATE_INFO};
    rs.cullMode = VK_CULL_MODE_BACK_BIT; rs.frontFace = VK_FRONT_FACE_COUNTER_CLOCKWISE; rs.lineWidth = 1;
    VkPipelineMultisampleStateCreateInfo ms{VK_STRUCTURE_TYPE_PIPELINE_MULTISAMPLE_STATE_CREATE_INFO}; ms.rasterizationSamples = VK_SAMPLE_COUNT_1_BIT;
    VkPipelineDepthStencilStateCreateInfo ds{VK_STRUCTURE_TYPE_PIPELINE_DEPTH_STENCIL_STATE_CREATE_INFO};
    ds.depthTestEnable = ds.depthWriteEnable = VK_TRUE; ds.depthCompareOp = VK_COMPARE_OP_LESS;
    VkPipelineColorBlendAttachmentState ba{}; ba.colorWriteMask = 0xF;
    VkPipelineColorBlendStateCreateInfo cb{VK_STRUCTURE_TYPE_PIPELINE_COLOR_BLEND_STATE_CREATE_INFO}; cb.attachmentCount = 1; cb.pAttachments = &ba;
    VkDynamicState dyn[] = {VK_DYNAMIC_STATE_VIEWPORT, VK_DYNAMIC_STATE_SCISSOR};
    VkPipelineDynamicStateCreateInfo dy{VK_STRUCTURE_TYPE_PIPELINE_DYNAMIC_STATE_CREATE_INFO}; dy.dynamicStateCount = 2; dy.pDynamicStates = dyn;
    VkGraphicsPipelineCreateInfo g{VK_STRUCTURE_TYPE_GRAPHICS_PIPELINE_CREATE_INFO};
    g.stageCount = 2; g.pStages = st; g.pVertexInputState = &vi; g.pInputAssemblyState = &ia; g.pViewportState = &vp; g.pRasterizationState = &rs;
    g.pMultisampleState = &ms; g.pDepthStencilState = &ds; g.pColorBlendState = &cb; g.pDynamicState = &dy; g.layout = layout_; g.renderPass = rp_;
    bool good = ok(vkCreateGraphicsPipelines(dev_, VK_NULL_HANDLE, 1, &g, nullptr, &pipe_), "vkCreateGraphicsPipelines");
    for (auto m : mods) vkDestroyShaderModule(dev_, m, nullptr);
    return good;
}

bool Renderer::createSwapchain() {
    VkSurfaceCapabilitiesKHR c;
    if (!ok(vkGetPhysicalDeviceSurfaceCapabilitiesKHR(pd_, surf_, &c), "свойства поверхности")) return false;
    logical_ = c.currentExtent;
    if (logical_.width == UINT32_MAX) logical_ = {1280, 720};   // размер выбираем сами (тест без экрана)
    transform_ = c.currentTransform;
    if (!(transform_ & (VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR | VK_SURFACE_TRANSFORM_ROTATE_90_BIT_KHR | VK_SURFACE_TRANSFORM_ROTATE_180_BIT_KHR | VK_SURFACE_TRANSFORM_ROTATE_270_BIT_KHR)))
        transform_ = VK_SURFACE_TRANSFORM_IDENTITY_BIT_KHR;
    image_ = sideways(transform_) ? VkExtent2D{logical_.height, logical_.width} : logical_;

    uint32_t n = 0; vkGetPhysicalDeviceSurfacePresentModesKHR(pd_, surf_, &n, nullptr);
    std::vector<VkPresentModeKHR> pm(n); vkGetPhysicalDeviceSurfacePresentModesKHR(pd_, surf_, &n, pm.data());
    VkPresentModeKHR mode = VK_PRESENT_MODE_FIFO_KHR;
    if (!vsync_) for (auto m : {VK_PRESENT_MODE_MAILBOX_KHR, VK_PRESENT_MODE_IMMEDIATE_KHR})
        if (std::find(pm.begin(), pm.end(), m) != pm.end()) mode = m;
    stats_.presentMode = mode == VK_PRESENT_MODE_FIFO_KHR ? "FIFO" : mode == VK_PRESENT_MODE_MAILBOX_KHR ? "MAILBOX" : "IMMEDIATE";

    VkSwapchainCreateInfoKHR s{VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR};
    s.surface = surf_; s.minImageCount = std::max(3u, c.minImageCount);
    if (c.maxImageCount) s.minImageCount = std::min(s.minImageCount, c.maxImageCount);
    s.imageFormat = fmt_.format; s.imageColorSpace = fmt_.colorSpace; s.imageExtent = image_; s.imageArrayLayers = 1;
    s.imageUsage = VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | (allowCapture_ ? VK_IMAGE_USAGE_TRANSFER_SRC_BIT : 0);
    s.preTransform = transform_; s.presentMode = mode; s.clipped = VK_TRUE;
    s.compositeAlpha = (c.supportedCompositeAlpha & VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR) ? VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR : VK_COMPOSITE_ALPHA_INHERIT_BIT_KHR;
    if (!ok(vkCreateSwapchainKHR(dev_, &s, nullptr, &swap_), "vkCreateSwapchainKHR")) return false;
    vkGetSwapchainImagesKHR(dev_, swap_, &n, nullptr); images_.resize(n); vkGetSwapchainImagesKHR(dev_, swap_, &n, images_.data());

    VkImageCreateInfo ic{VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO};
    ic.imageType = VK_IMAGE_TYPE_2D; ic.format = depthFmt_; ic.extent = {image_.width, image_.height, 1}; ic.mipLevels = ic.arrayLayers = 1;
    ic.samples = VK_SAMPLE_COUNT_1_BIT; ic.usage = VK_IMAGE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT | VK_IMAGE_USAGE_TRANSIENT_ATTACHMENT_BIT;
    if (!ok(vkCreateImage(dev_, &ic, nullptr, &depth_), "буфер глубины")) return false;
    VkMemoryRequirements mr; vkGetImageMemoryRequirements(dev_, depth_, &mr);
    int t = memoryType(mr.memoryTypeBits, VK_MEMORY_PROPERTY_LAZILY_ALLOCATED_BIT);   // на тайловых GPU глубина не займёт ОЗУ
    if (t < 0) t = memoryType(mr.memoryTypeBits, VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT);
    if (t < 0) return fail("нет памяти для глубины");
    VkMemoryAllocateInfo mai{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO}; mai.allocationSize = mr.size; mai.memoryTypeIndex = (uint32_t)t;
    if (!ok(vkAllocateMemory(dev_, &mai, nullptr, &depthMem_), "память глубины") || !ok(vkBindImageMemory(dev_, depth_, depthMem_, 0), "vkBindImageMemory")) return false;
    auto view = [&](VkImage img, VkFormat f, VkImageAspectFlags a, VkImageView* out) {
        VkImageViewCreateInfo v{VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO};
        v.image = img; v.viewType = VK_IMAGE_VIEW_TYPE_2D; v.format = f; v.subresourceRange = {a, 0, 1, 0, 1};
        return ok(vkCreateImageView(dev_, &v, nullptr, out), "vkCreateImageView");
    };
    if (!view(depth_, depthFmt_, VK_IMAGE_ASPECT_DEPTH_BIT, &depthView_)) return false;
    views_.resize(n); fbs_.resize(n); rendered_.resize(n);
    for (uint32_t i = 0; i < n; i++) {
        if (!view(images_[i], fmt_.format, VK_IMAGE_ASPECT_COLOR_BIT, &views_[i])) return false;
        VkImageView av[2] = {views_[i], depthView_};
        VkFramebufferCreateInfo f{VK_STRUCTURE_TYPE_FRAMEBUFFER_CREATE_INFO};
        f.renderPass = rp_; f.attachmentCount = 2; f.pAttachments = av; f.width = image_.width; f.height = image_.height; f.layers = 1;
        VkSemaphoreCreateInfo sci{VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO};
        if (!ok(vkCreateFramebuffer(dev_, &f, nullptr, &fbs_[i]), "vkCreateFramebuffer") || !ok(vkCreateSemaphore(dev_, &sci, nullptr, &rendered_[i]), "vkCreateSemaphore")) return false;
    }
    stats_.width = logical_.width; stats_.height = logical_.height;
    LOGI("swapchain %ux%u transform=%d %s images=%u", image_.width, image_.height, (int)transform_, stats_.presentMode.c_str(), n);
    return true;
}

void Renderer::destroySwapchain() {
    if (!dev_) return;
    vkDeviceWaitIdle(dev_);
    for (auto f : fbs_) vkDestroyFramebuffer(dev_, f, nullptr);
    for (auto v : views_) vkDestroyImageView(dev_, v, nullptr);
    for (auto s : rendered_) vkDestroySemaphore(dev_, s, nullptr);
    fbs_.clear(); views_.clear(); rendered_.clear(); images_.clear();
    vkDestroyImageView(dev_, depthView_, nullptr); vkDestroyImage(dev_, depth_, nullptr); vkFreeMemory(dev_, depthMem_, nullptr);
    vkDestroySwapchainKHR(dev_, swap_, nullptr);
    depthView_ = {}; depth_ = {}; depthMem_ = {}; swap_ = {};
}

bool Renderer::frame(Game& game, float dt) {
    if (vsync_ != wantVsync_) { vsync_ = wantVsync_; dirty_ = true; }
    if (dirty_) { destroySwapchain(); if (!createSwapchain()) return false; dirty_ = false; }
    if (stress_ != wantStress_) {
        vkDeviceWaitIdle(dev_); destroy(stressBuf_);
        stress_ = wantStress_; stressCount_ = (uint32_t)stress_;
        if (stress_ && !uploadInstances(Game::stress(stress_), stressBuf_)) return false;
    }
    Frame& f = frames_[cur_];
    if (!ok(vkWaitForFences(dev_, 1, &f.fence, VK_TRUE, UINT64_MAX), "vkWaitForFences")) return false;
    if (f.query && f.queried) {
        uint64_t ts[2];
        if (vkGetQueryPoolResults(dev_, f.query, 0, 2, sizeof ts, ts, 8, VK_QUERY_RESULT_64_BIT) == VK_SUCCESS) {
            gpuSum_ += (float)(((ts[1] - ts[0]) & tsMask_) * (double)tsPeriod_ * 1e-6); gpuN_++;
        }
    }
    uint32_t idx = 0;
    VkResult r = vkAcquireNextImageKHR(dev_, swap_, UINT64_MAX, f.acquired, VK_NULL_HANDLE, &idx);
    if (r == VK_ERROR_OUT_OF_DATE_KHR) { dirty_ = true; return true; }
    if (r != VK_SUBOPTIMAL_KHR && !ok(r, "vkAcquireNextImageKHR")) return false;
    auto t1 = std::chrono::steady_clock::now();   // ожидание vsync в время CPU не входит
    vkResetFences(dev_, 1, &f.fence);
    vkResetCommandPool(dev_, f.pool, 0);

    VkCommandBufferBeginInfo bi{VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO}; bi.flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT;
    vkBeginCommandBuffer(f.cmd, &bi);
    if (f.query) { vkCmdResetQueryPool(f.cmd, f.query, 0, 2); vkCmdWriteTimestamp(f.cmd, VK_PIPELINE_STAGE_TOP_OF_PIPE_BIT, f.query, 0); }
    VkClearValue cv[2]{}; cv[0].color = {{.55f, .65f, .75f, 1}}; cv[1].depthStencil = {1, 0};
    VkRenderPassBeginInfo rb{VK_STRUCTURE_TYPE_RENDER_PASS_BEGIN_INFO};
    rb.renderPass = rp_; rb.framebuffer = fbs_[idx]; rb.renderArea.extent = image_; rb.clearValueCount = 2; rb.pClearValues = cv;
    vkCmdBeginRenderPass(f.cmd, &rb, VK_SUBPASS_CONTENTS_INLINE);
    VkViewport vp{0, 0, (float)image_.width, (float)image_.height, 0, 1}; VkRect2D sc{{0, 0}, image_};
    vkCmdSetViewport(f.cmd, 0, 1, &vp); vkCmdSetScissor(f.cmd, 0, 1, &sc);
    vkCmdBindPipeline(f.cmd, VK_PIPELINE_BIND_POINT_GRAPHICS, pipe_);
    Push pc; pc.vp = preRotate(game.viewProj((float)logical_.width / (float)logical_.height), transform_);
    memcpy(pc.camTime, game.eye(), 12); pc.camTime[3] = game.time();
    vkCmdPushConstants(f.cmd, layout_, VK_SHADER_STAGE_VERTEX_BIT | VK_SHADER_STAGE_FRAGMENT_BIT, 0, sizeof pc, &pc);
    VkDeviceSize off = 0;
    vkCmdBindVertexBuffers(f.cmd, 0, 1, &arenaBuf_.buf, &off);
    vkCmdDraw(f.cmd, 36, arenaCount_, 0, 0);
    uint32_t draws = 1;
    if (stressCount_) {
        vkCmdBindVertexBuffers(f.cmd, 0, 1, &stressBuf_.buf, &off);
        for (uint32_t i = 0; i < stressCount_; i += kInstancesPerDraw, draws++)
            vkCmdDraw(f.cmd, 36, std::min(kInstancesPerDraw, stressCount_ - i), 0, i);
    }
    vkCmdEndRenderPass(f.cmd);
    if (f.query) { vkCmdWriteTimestamp(f.cmd, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, f.query, 1); f.queried = true; }
    stats_.draws = draws; stats_.triangles = (arenaCount_ + stressCount_) * 12;

    Buffer shot; const VkDeviceSize shotSize = (VkDeviceSize)image_.width * image_.height * 4;
    bool shoot = capture_ && allowCapture_;
    if (shoot) {
        VkBufferCreateInfo b{VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO}; b.size = shotSize; b.usage = VK_BUFFER_USAGE_TRANSFER_DST_BIT;
        if (!ok(vkCreateBuffer(dev_, &b, nullptr, &shot.buf), "буфер снимка")) return false;
        VkMemoryRequirements mr; vkGetBufferMemoryRequirements(dev_, shot.buf, &mr);
        VkMemoryAllocateInfo mai{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO}; mai.allocationSize = mr.size;
        int mt = memoryType(mr.memoryTypeBits, VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | VK_MEMORY_PROPERTY_HOST_COHERENT_BIT);
        mai.memoryTypeIndex = (uint32_t)std::max(mt, 0);
        if (!ok(vkAllocateMemory(dev_, &mai, nullptr, &shot.mem), "память снимка") || !ok(vkBindBufferMemory(dev_, shot.buf, shot.mem, 0), "память снимка")) return false;
        VkImageMemoryBarrier b1{VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
        b1.srcAccessMask = VK_ACCESS_COLOR_ATTACHMENT_WRITE_BIT; b1.dstAccessMask = VK_ACCESS_TRANSFER_READ_BIT;
        b1.oldLayout = VK_IMAGE_LAYOUT_PRESENT_SRC_KHR; b1.newLayout = VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL;
        b1.srcQueueFamilyIndex = b1.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED; b1.image = images_[idx]; b1.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
        vkCmdPipelineBarrier(f.cmd, VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT, VK_PIPELINE_STAGE_TRANSFER_BIT, 0, 0, nullptr, 0, nullptr, 1, &b1);
        VkBufferImageCopy cp{}; cp.imageSubresource = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1}; cp.imageExtent = {image_.width, image_.height, 1};
        vkCmdCopyImageToBuffer(f.cmd, images_[idx], VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL, shot.buf, 1, &cp);
        std::swap(b1.oldLayout, b1.newLayout); b1.srcAccessMask = VK_ACCESS_TRANSFER_READ_BIT; b1.dstAccessMask = 0;
        vkCmdPipelineBarrier(f.cmd, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, 0, 0, nullptr, 0, nullptr, 1, &b1);
    }
    if (!ok(vkEndCommandBuffer(f.cmd), "vkEndCommandBuffer")) return false;

    VkPipelineStageFlags ws = VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT;
    VkSubmitInfo si{VK_STRUCTURE_TYPE_SUBMIT_INFO};
    si.waitSemaphoreCount = 1; si.pWaitSemaphores = &f.acquired; si.pWaitDstStageMask = &ws;
    si.commandBufferCount = 1; si.pCommandBuffers = &f.cmd; si.signalSemaphoreCount = 1; si.pSignalSemaphores = &rendered_[idx];
    if (!ok(vkQueueSubmit(queue_, 1, &si, f.fence), "vkQueueSubmit")) return false;
    if (shoot) {
        void* p; vkWaitForFences(dev_, 1, &f.fence, VK_TRUE, UINT64_MAX);
        if (ok(vkMapMemory(dev_, shot.mem, 0, VK_WHOLE_SIZE, 0, &p), "vkMapMemory")) {
            capture_->assign((uint8_t*)p, (uint8_t*)p + shotSize); vkUnmapMemory(dev_, shot.mem);
            if (fmt_.format == VK_FORMAT_B8G8R8A8_UNORM) for (size_t i = 0; i < shotSize; i += 4) std::swap((*capture_)[i], (*capture_)[i + 2]);
        }
        destroy(shot); capture_ = nullptr;
    }
    auto t2 = std::chrono::steady_clock::now();
    VkPresentInfoKHR pi{VK_STRUCTURE_TYPE_PRESENT_INFO_KHR};
    pi.waitSemaphoreCount = 1; pi.pWaitSemaphores = &rendered_[idx]; pi.swapchainCount = 1; pi.pSwapchains = &swap_; pi.pImageIndices = &idx;
    r = vkQueuePresentKHR(queue_, &pi);
    cur_ = (cur_ + 1) % kFrames;
    if (r == VK_ERROR_OUT_OF_DATE_KHR) dirty_ = true;
    else if (r == VK_SUBOPTIMAL_KHR) {   // пересоздаём, только если экран действительно повернулся или изменил размер
        VkSurfaceCapabilitiesKHR c;
        if (vkGetPhysicalDeviceSurfaceCapabilitiesKHR(pd_, surf_, &c) == VK_SUCCESS &&
            (c.currentTransform != transform_ || c.currentExtent.width != logical_.width || c.currentExtent.height != logical_.height)) dirty_ = true;
    } else if (!ok(r, "vkQueuePresentKHR")) return false;
    accountFrame(dt, std::chrono::duration<float, std::milli>(t2 - t1).count());
    return true;
}

void Renderer::accountFrame(float dt, float cpuMs) {
    window_.push_back(dt * 1000); windowTime_ += dt; cpuSum_ += cpuMs;
    if (windowTime_ < 1.f) return;
    size_t n = window_.size();
    stats_.fps = n / windowTime_; stats_.avgMs = windowTime_ * 1000 / n; stats_.cpuMs = cpuSum_ / n;
    stats_.gpuMs = gpuN_ ? gpuSum_ / gpuN_ : -1;
    std::sort(window_.begin(), window_.end(), std::greater<float>());
    size_t k = std::max<size_t>(1, n / 100); float s = 0;
    for (size_t i = 0; i < k; i++) s += window_[i];
    stats_.low1Fps = 1000.f * k / s; stats_.maxMs = window_[0];
    window_.clear(); windowTime_ = cpuSum_ = gpuSum_ = 0; gpuN_ = 0;
}

void Renderer::shutdown() {
    if (dev_) {
        destroySwapchain(); destroy(arenaBuf_); destroy(stressBuf_);
        for (auto& f : frames_) {
            vkDestroyQueryPool(dev_, f.query, nullptr); vkDestroyFence(dev_, f.fence, nullptr);
            vkDestroySemaphore(dev_, f.acquired, nullptr); vkDestroyCommandPool(dev_, f.pool, nullptr); f = {};
        }
        vkDestroyPipeline(dev_, pipe_, nullptr); vkDestroyPipelineLayout(dev_, layout_, nullptr); vkDestroyRenderPass(dev_, rp_, nullptr);
        vkDestroyDevice(dev_, nullptr); dev_ = {};
    }
    if (inst_) {
        vkDestroySurfaceKHR(inst_, surf_, nullptr);
        if (dbg_) ((PFN_vkDestroyDebugUtilsMessengerEXT)vkGetInstanceProcAddr(inst_, "vkDestroyDebugUtilsMessengerEXT"))(inst_, dbg_, nullptr);
        vkDestroyInstance(inst_, nullptr); inst_ = {}; surf_ = {}; dbg_ = {};
    }
}
