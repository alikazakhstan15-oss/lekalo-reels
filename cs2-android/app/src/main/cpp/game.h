// Нейтральная тестовая сцена, камера от первого лица и сенсорный ввод. Без зависимостей от платформы.
#pragma once
#include <cmath>
#include <mutex>
#include <vector>

struct Instance { float center[3], spin, half[3], phase, color[4]; };   // ровно как во входах scene.vert
struct Mat4 { float m[16]; };                                           // по столбцам

enum class TouchAction { Down, Move, Up, CancelAll };

class Game {
public:
    Game();
    // Вызываются из UI-потока.
    void touch(TouchAction a, int id, float x, float y);
    void setViewSize(float w, float h);
    void jump();
    // Вызываются из потока рендера.
    void update(float dt);
    Mat4 viewProj(float aspect) const;
    const float* eye() const { return eye_; }
    float yaw() const { return yaw_; }
    float time() const { return time_; }
    const std::vector<Instance>& arena() const { return arena_; }
    static std::vector<Instance> stress(int count);

private:
    bool collides(float x, float y, float z) const;
    std::mutex mu_;
    std::vector<Instance> arena_;
    float w_ = 1, h_ = 1;
    int moveId_ = -1, lookId_ = -1;
    float moveX0_ = 0, moveY0_ = 0, moveX_ = 0, moveY_ = 0;   // отклонение стика, -1..1
    float lookX_ = 0, lookY_ = 0, lookDX_ = 0, lookDY_ = 0;   // накопленный поворот, пиксели
    bool jump_ = false;
    float pos_[3] = {0, 0, 14}, vy_ = 0, yaw_ = 0, pitch_ = 0, eye_[3] = {0, 1.7f, 14}, time_ = 0;
    bool ground_ = true;
};
