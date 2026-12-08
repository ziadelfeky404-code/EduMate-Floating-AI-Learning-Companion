#ifndef RUNNER_MASCOT_OVERLAY_WINDOW_H_
#define RUNNER_MASCOT_OVERLAY_WINDOW_H_

#include <windows.h>

#include <string>
#include <functional>

class MascotOverlayWindow {
 public:
  explicit MascotOverlayWindow(HWND main_window);
  ~MascotOverlayWindow();

  bool Show(const std::wstring& mascot_name, COLORREF mascot_color,
            bool captions_enabled, bool is_arabic, bool animate,
            const std::wstring& speech, const std::string& character_state);
  void Hide(bool notify_visibility = false);
  bool IsVisible() const;
  bool SetPosition(int x, int y);
  void UpdateCharacter(const std::wstring& mascot_name, COLORREF mascot_color,
                       bool captions_enabled, bool is_arabic, bool animate,
                       const std::wstring& speech,
                       const std::string& character_state);
  void SetVisibilityChangedCallback(std::function<void(bool)> callback);

 private:
  bool SetPhysicalPosition(int x, int y);

  static LRESULT CALLBACK WndProc(HWND window, UINT message, WPARAM wparam,
                                  LPARAM lparam);
  LRESULT HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);
  void Paint();
  void OpenApplication();
  void ClampToDesktop(int* x, int* y) const;

  HWND main_window_ = nullptr;
  HWND window_ = nullptr;
  int x_ = 0;
  int y_ = 0;
  int drag_x_ = 0;
  int drag_y_ = 0;
  bool dragging_ = false;
  bool moved_ = false;
  std::wstring mascot_name_ = L"Mishmish";
  COLORREF mascot_color_ = RGB(22, 135, 217);
  bool captions_enabled_ = true;
  bool is_arabic_ = true;
  bool animate_ = true;
  std::wstring speech_;
  std::string character_state_ = "idle";
  std::function<void(bool)> visibility_changed_callback_;
  ULONGLONG animation_start_ = 0;
};

#endif  // RUNNER_MASCOT_OVERLAY_WINDOW_H_
