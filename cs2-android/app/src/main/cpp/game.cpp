#include "game.h"
#include <algorithm>

namespace {
constexpr float kRadius = 0.35f, kHeight = 1.8f, kEye = 1.7f, kSpeed = 6.0f, kGravity = 20.0f, kJump = 7.0f;
Instance box(float x, float y, float z, float hx, float hy, float hz, float r, float g, float b) {
    return {{x, y, z}, 0, {hx, hy, hz}, 0, {r, g, b, 1}};
}
Mat4 mul(const Mat4& a, const Mat4& b) {
    Mat4 r{};
    for (int c = 0; c < 4; c++) for (int i = 0; i < 4; i++) for (int k = 0; k < 4; k++)
        r.m[c * 4 + i] += a.m[k * 4 + i] * b.m[c * 4 + k];
    return r;
}
}

Game::Game() {
    auto& a = arena_;
    a.push_back(box(0, -0.5f, 0, 30, 0.5f, 30, .62f, .63f, .65f));                 // пол
    a.push_back(box(0, 2, -30.5f, 31, 2, .5f, .50f, .56f, .64f));                  // стены
    a.push_back(box(0, 2, 30.5f, 31, 2, .5f, .50f, .56f, .64f));
    a.push_back(box(-30.5f, 2, 0, .5f, 2, 30, .56f, .52f, .62f));
    a.push_back(box(30.5f, 2, 0, .5f, 2, 30, .56f, .52f, .62f));
    for (int i = 0; i < 6; i++)                                                    // ступени
        a.push_back(box(-9, .25f * (i + 1), 2 - i * 1.0f, 2, .25f * (i + 1), .5f, .75f, .62f, .38f));
    a.push_back(box(-9, 1.5f, -6, 2, 1.5f, 2.5f, .70f, .55f, .35f));
    for (int x = -2; x <= 2; x++) for (int z = -2; z <= 1; z++) {                  // колонны и блоки
        if (x == -1) continue;
        bool tall = (x + z) & 1;
        float h = tall ? 1.6f : .5f;
        a.push_back(box(x * 8.f + 4, h, z * 9.f - 2, tall ? .6f : 1.1f, h, tall ? .6f : 1.1f,
                        tall ? .35f : .78f, tall ? .58f : .42f, tall ? .62f : .36f));
    }
}

std::vector<Instance> Game::stress(int count) {
    std::vector<Instance> v;
    v.reserve(count);
    int side = std::max(1, (int)std::ceil(std::cbrt((double)count)));
    float step = 50.0f / side;
    for (int i = 0; i < count; i++) {
        int x = i % side, y = (i / side) % side, z = i / (side * side);
        float s = std::min(.35f, step * .25f), t = (float)(i % 97) / 97.f;
        v.push_back({{-25 + (x + .5f) * step, 5 + y * step * .5f, -25 + (z + .5f) * step}, .5f + t,
                     {s, s, s}, t * 6.28f, {.4f + .5f * t, .6f, .9f - .5f * t, 0}});
    }
    return v;
}

void Game::setViewSize(float w, float h) { std::lock_guard<std::mutex> l(mu_); w_ = std::max(w, 1.f); h_ = std::max(h, 1.f); }
void Game::jump() { std::lock_guard<std::mutex> l(mu_); jump_ = true; }

void Game::touch(TouchAction a, int id, float x, float y) {
    std::lock_guard<std::mutex> l(mu_);
    switch (a) {
    case TouchAction::Down:
        if (x < w_ * .45f) {
            if (moveId_ < 0) { moveId_ = id; moveX0_ = x; moveY0_ = y; moveX_ = moveY_ = 0; }
        } else if (lookId_ < 0) { lookId_ = id; lookX_ = x; lookY_ = y; }
        break;
    case TouchAction::Move:
        if (id == moveId_) {
            float r = h_ * .16f, dx = (x - moveX0_) / r, dy = (y - moveY0_) / r, len = std::hypot(dx, dy);
            if (len > 1) { dx /= len; dy /= len; }
            moveX_ = dx; moveY_ = dy;
        } else if (id == lookId_) {
            lookDX_ += x - lookX_; lookDY_ += y - lookY_; lookX_ = x; lookY_ = y;
        }
        break;
    case TouchAction::Up:
        if (id == moveId_) { moveId_ = -1; moveX_ = moveY_ = 0; }
        if (id == lookId_) lookId_ = -1;
        break;
    case TouchAction::CancelAll:
        moveId_ = lookId_ = -1; moveX_ = moveY_ = 0;
        break;
    }
}

bool Game::collides(float x, float y, float z) const {
    for (const auto& b : arena_)
        if (std::fabs(x - b.center[0]) < b.half[0] + kRadius && std::fabs(z - b.center[2]) < b.half[2] + kRadius &&
            y < b.center[1] + b.half[1] && y + kHeight > b.center[1] - b.half[1]) return true;
    return false;
}

void Game::update(float dt) {
    dt = std::min(dt, .05f);   // после паузы не проваливаемся сквозь пол
    time_ += dt;
    float mx, my; bool jump;
    {
        std::lock_guard<std::mutex> l(mu_);
        yaw_ += lookDX_ / h_ * 2.6f;
        pitch_ = std::clamp(pitch_ - lookDY_ / h_ * 2.2f, -1.5f, 1.5f);
        lookDX_ = lookDY_ = 0;
        mx = moveX_; my = moveY_; jump = jump_; jump_ = false;
    }
    float s = std::sin(yaw_), c = std::cos(yaw_);
    float vx = (c * mx - s * my) * kSpeed, vz = (s * mx + c * my) * kSpeed;
    // Каждая ось отдельно: скольжение вдоль стен; невысокие ступени перешагиваем.
    auto slide = [&](int axis, float d) {
        float n[3] = {pos_[0], pos_[1], pos_[2]};
        n[axis] += d;
        if (collides(n[0], n[1], n[2])) {
            if (!ground_ || collides(n[0], n[1] + .55f, n[2])) return;
            n[1] += .55f;
        }
        for (int i = 0; i < 3; i++) pos_[i] = n[i];
    };
    slide(0, vx * dt); slide(2, vz * dt);
    if (jump && ground_) vy_ = kJump;
    vy_ -= kGravity * dt;
    float ny = pos_[1] + vy_ * dt;
    ground_ = false;
    if (collides(pos_[0], ny, pos_[2])) {
        if (vy_ < 0) {   // ставим ровно на поверхность, а не зависаем над ней
            float top = -1e9f;
            for (const auto& b : arena_)
                if (std::fabs(pos_[0] - b.center[0]) < b.half[0] + kRadius && std::fabs(pos_[2] - b.center[2]) < b.half[2] + kRadius) {
                    float t = b.center[1] + b.half[1];
                    if (t <= pos_[1] + 1e-3f) top = std::max(top, t);
                }
            if (top > -1e8f) pos_[1] = top;
            ground_ = true;
        }
        vy_ = 0;
    } else pos_[1] = ny;
    eye_[0] = pos_[0]; eye_[2] = pos_[2];
    eye_[1] += (pos_[1] + kEye - eye_[1]) * std::min(1.f, dt * 18);   // сглаживание ступеней
}

Mat4 Game::viewProj(float aspect) const {
    float cy = std::cos(yaw_), sy = std::sin(yaw_), cp = std::cos(pitch_), sp = std::sin(pitch_);
    float r[3] = {cy, 0, sy}, f[3] = {sy * cp, sp, -cy * cp};
    float u[3] = {-sy * sp, cp, cy * sp};
    auto dot = [&](const float* a) { return a[0] * eye_[0] + a[1] * eye_[1] + a[2] * eye_[2]; };
    Mat4 v{{r[0], u[0], -f[0], 0, r[1], u[1], -f[1], 0, r[2], u[2], -f[2], 0, -dot(r), -dot(u), dot(f), 1}};
    const float fy = 1.f / std::tan(.5f * 1.2f), zn = .05f, zf = 250.f;
    Mat4 p{};
    p.m[0] = fy / aspect; p.m[5] = -fy;                       // в Vulkan ось Y направлена вниз
    p.m[10] = zf / (zn - zf); p.m[11] = -1; p.m[14] = zn * zf / (zn - zf);
    return mul(p, v);
}
