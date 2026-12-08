#include "mascot_overlay_window.h"

#include <windowsx.h>

#include <algorithm>
#include <cmath>
#include <cstdlib>

namespace {

constexpr wchar_t kOverlayClassName[] = L"EDUMATE_MASCOT_OVERLAY";
constexpr int kOverlayWidth = 210;
constexpr int kOverlayHeight = 210;
constexpr COLORREF kTransparentColor = RGB(255, 0, 255);

UINT GetWindowDpi(HWND window) {
  const HMODULE user32 = GetModuleHandleW(L"user32.dll");
  if (!user32) return 96;
  using GetDpiForWindowFunction = UINT(WINAPI*)(HWND);
  const auto get_dpi = reinterpret_cast<GetDpiForWindowFunction>(
      GetProcAddress(user32, "GetDpiForWindow"));
  return get_dpi ? get_dpi(window) : 96;
}

void DrawMascot(HWND window, HDC dc, ULONGLONG elapsed_ms,
                const std::wstring& mascot_name, COLORREF mascot_color,
                bool captions_enabled, bool is_arabic, bool animate,
                const std::wstring& speech,
                const std::string& character_state) {
  RECT client{};
  GetClientRect(window, &client);
  HBRUSH transparent_brush = CreateSolidBrush(kTransparentColor);
  FillRect(dc, &client, transparent_brush);
  DeleteObject(transparent_brush);

  SetBkMode(dc, TRANSPARENT);
  SetTextColor(dc, RGB(22, 50, 79));
  HFONT font = CreateFontW(
      -15, 0, 0, 0, FW_BOLD, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
      OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
      DEFAULT_PITCH | FF_DONTCARE, L"Segoe UI");
  HGDIOBJ old_font = SelectObject(dc, font);

  HBRUSH bubble_brush = nullptr;
  HPEN bubble_pen = nullptr;
  HBRUSH close_brush = nullptr;
  HGDIOBJ old_brush = GetStockObject(NULL_BRUSH);
  HGDIOBJ old_pen = GetStockObject(NULL_PEN);
  if (captions_enabled) {
    RECT bubble{16, 8, 194, 44};
    bubble_brush = CreateSolidBrush(RGB(255, 255, 255));
    bubble_pen = CreatePen(PS_SOLID, 2, RGB(22, 135, 217));
    old_brush = SelectObject(dc, bubble_brush);
    old_pen = SelectObject(dc, bubble_pen);
    RoundRect(dc, bubble.left, bubble.top, bubble.right, bubble.bottom, 14, 14);
    const std::wstring greeting = speech.empty()
        ? mascot_name + (is_arabic ? L" \u0645\u0639\u0643!" : L" is here!")
        : speech;
    DrawTextW(dc, greeting.c_str(), -1, &bubble,
              DT_CENTER | DT_VCENTER | DT_WORDBREAK |
                  (is_arabic ? DT_RTLREADING : 0));
  }
  close_brush = CreateSolidBrush(RGB(230, 82, 82));
  SelectObject(dc, close_brush);
  Ellipse(dc, 174, 15, 194, 35);
  SetTextColor(dc, RGB(255, 255, 255));
  RECT close_label{174, 14, 194, 36};
  DrawTextW(dc, L"x", -1, &close_label,
            DT_CENTER | DT_VCENTER | DT_SINGLELINE);

  const double cycle = static_cast<double>(elapsed_ms % 1400ULL) / 1400.0;
  const int bob = animate
      ? static_cast<int>(
            std::round(std::sin(cycle * 2.0 * 3.141592653589793) * 3.0))
      : 0;
  const int body_y = 120 - bob;
  HBRUSH body_brush = CreateSolidBrush(mascot_color);
  HPEN body_pen = CreatePen(PS_SOLID, 3, RGB(7, 90, 158));
  SelectObject(dc, body_brush);
  SelectObject(dc, body_pen);
  Ellipse(dc, 51, body_y - 49, 159, body_y + 59);

  HBRUSH shine_brush = CreateSolidBrush(RGB(145, 215, 255));
  SelectObject(dc, shine_brush);
  SelectObject(dc, GetStockObject(NULL_PEN));
  Ellipse(dc, 68, body_y - 37, 112, body_y - 12);

  HBRUSH eye_brush = CreateSolidBrush(RGB(255, 255, 255));
  SelectObject(dc, eye_brush);
  const bool blinking = animate && elapsed_ms % 4200ULL < 150ULL;
  const int eye_half_height = blinking ? 2 : 15;
  const int pupil_half_height = blinking ? 1 : 8;
  Ellipse(dc, 76, body_y - 16 - eye_half_height,
          98, body_y - 16 + eye_half_height);
  Ellipse(dc, 112, body_y - 16 - eye_half_height,
          134, body_y - 16 + eye_half_height);
  HBRUSH pupil_brush = CreateSolidBrush(RGB(22, 50, 79));
  SelectObject(dc, pupil_brush);
  if (!blinking) {
    Ellipse(dc, 83, body_y - 16 - pupil_half_height,
            94, body_y - 16 + pupil_half_height);
    Ellipse(dc, 119, body_y - 16 - pupil_half_height,
            130, body_y - 16 + pupil_half_height);
  }

  HBRUSH cheek_brush = CreateSolidBrush(RGB(255, 153, 160));
  SelectObject(dc, cheek_brush);
  Ellipse(dc, 63, body_y + 16, 80, body_y + 28);
  Ellipse(dc, 130, body_y + 16, 147, body_y + 28);

  HPEN mouth_pen = CreatePen(PS_SOLID, 3, RGB(136, 14, 79));
  SelectObject(dc, mouth_pen);
  SelectObject(dc, GetStockObject(NULL_BRUSH));
  const int smile_depth = character_state == "celebrating" ? 48 : 40;
  POINT smile[] = {{91, body_y + 24}, {100, body_y + smile_depth},
                   {118, body_y + smile_depth}, {127, body_y + 24}};
  PolyBezier(dc, smile, 4);

  SelectObject(dc, old_font);
  SelectObject(dc, old_brush);
  SelectObject(dc, old_pen);
  DeleteObject(font);
  if (bubble_brush) DeleteObject(bubble_brush);
  if (bubble_pen) DeleteObject(bubble_pen);
  DeleteObject(close_brush);
  DeleteObject(body_brush);
  DeleteObject(body_pen);
  DeleteObject(shine_brush);
  DeleteObject(eye_brush);
  DeleteObject(pupil_brush);
  DeleteObject(cheek_brush);
  DeleteObject(mouth_pen);
}

}  // namespace

MascotOverlayWindow::MascotOverlayWindow(HWND main_window)
    : main_window_(main_window) {
  RECT main_bounds{};
  if (main_window_ && GetWindowRect(main_window_, &main_bounds)) {
    x_ = main_bounds.right - kOverlayWidth - 24;
    y_ = main_bounds.top + 80;
  } else {
    RECT work_area{};
    SystemParametersInfoW(SPI_GETWORKAREA, 0, &work_area, 0);
    x_ = work_area.right - kOverlayWidth - 24;
    y_ = work_area.bottom - kOverlayHeight - 48;
  }
  ClampToDesktop(&x_, &y_);
}

MascotOverlayWindow::~MascotOverlayWindow() {
  if (window_) {
    DestroyWindow(window_);
  }
}

bool MascotOverlayWindow::Show(const std::wstring& mascot_name,
                               COLORREF mascot_color, bool captions_enabled,
                               bool is_arabic, bool animate,
                               const std::wstring& speech,
                               const std::string& character_state) {
  mascot_name_ = mascot_name;
  mascot_color_ = mascot_color;
  captions_enabled_ = captions_enabled;
  is_arabic_ = is_arabic;
  animate_ = animate;
  speech_ = speech;
  character_state_ = character_state;
  if (!window_) {
    WNDCLASSEXW window_class{};
    window_class.cbSize = sizeof(window_class);
    window_class.hInstance = GetModuleHandleW(nullptr);
    window_class.lpfnWndProc = MascotOverlayWindow::WndProc;
    window_class.lpszClassName = kOverlayClassName;
    window_class.hCursor = LoadCursorW(nullptr, IDC_HAND);
    if (!RegisterClassExW(&window_class) &&
        GetLastError() != ERROR_CLASS_ALREADY_EXISTS) {
      return false;
    }

    window_ = CreateWindowExW(
        WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_LAYERED | WS_EX_NOACTIVATE,
        kOverlayClassName, L"EduMate",
        WS_POPUP, x_, y_, kOverlayWidth, kOverlayHeight,
        nullptr, nullptr, GetModuleHandleW(nullptr), this);
    if (!window_) {
      return false;
    }

    if (!SetLayeredWindowAttributes(window_, kTransparentColor, 0,
                                    LWA_COLORKEY)) {
      DestroyWindow(window_);
      window_ = nullptr;
      return false;
    }
  }

  ShowWindow(window_, SW_SHOWNOACTIVATE);
  if (!SetWindowPos(window_, HWND_TOPMOST, x_, y_, kOverlayWidth,
                    kOverlayHeight, SWP_NOACTIVATE | SWP_SHOWWINDOW)) {
    Hide();
    return false;
  }
  animation_start_ = GetTickCount64();
  if (animate_) {
    SetTimer(window_, 1, 50, nullptr);
  } else {
    KillTimer(window_, 1);
  }
  InvalidateRect(window_, nullptr, FALSE);
  return true;
}

void MascotOverlayWindow::Hide(bool notify_visibility) {
  if (window_) {
    KillTimer(window_, 1);
    ShowWindow(window_, SW_HIDE);
    if (notify_visibility && visibility_changed_callback_) {
      visibility_changed_callback_(false);
    }
  }
}

bool MascotOverlayWindow::IsVisible() const {
  return window_ && IsWindowVisible(window_);
}

bool MascotOverlayWindow::SetPosition(int x, int y) {
  const UINT dpi = window_ ? GetWindowDpi(window_) : 96;
  return SetPhysicalPosition(
      static_cast<int>(std::lround(x * static_cast<double>(dpi) / 96.0)),
      static_cast<int>(std::lround(y * static_cast<double>(dpi) / 96.0)));
}

bool MascotOverlayWindow::SetPhysicalPosition(int x, int y) {
  x_ = x;
  y_ = y;
  ClampToDesktop(&x_, &y_);
  if (window_) {
    return SetWindowPos(window_, HWND_TOPMOST, x_, y_, 0, 0,
                        SWP_NOSIZE | SWP_NOACTIVATE) != FALSE;
  }
  return true;
}

void MascotOverlayWindow::UpdateCharacter(
    const std::wstring& mascot_name, COLORREF mascot_color,
    bool captions_enabled, bool is_arabic, bool animate,
    const std::wstring& speech, const std::string& character_state) {
  mascot_name_ = mascot_name;
  mascot_color_ = mascot_color;
  captions_enabled_ = captions_enabled;
  is_arabic_ = is_arabic;
  animate_ = animate;
  speech_ = speech;
  character_state_ = character_state;
  if (!window_) return;
  if (animate_ && IsVisible()) {
    SetTimer(window_, 1, 50, nullptr);
  } else {
    KillTimer(window_, 1);
  }
  InvalidateRect(window_, nullptr, FALSE);
}

void MascotOverlayWindow::SetVisibilityChangedCallback(
    std::function<void(bool)> callback) {
  visibility_changed_callback_ = std::move(callback);
}

void MascotOverlayWindow::ClampToDesktop(int* x, int* y) const {
  const int left = GetSystemMetrics(SM_XVIRTUALSCREEN);
  const int top = GetSystemMetrics(SM_YVIRTUALSCREEN);
  const int width = GetSystemMetrics(SM_CXVIRTUALSCREEN);
  const int height = GetSystemMetrics(SM_CYVIRTUALSCREEN);
  const int max_x = std::max(left, left + width - kOverlayWidth);
  const int max_y = std::max(top, top + height - kOverlayHeight);
  *x = std::clamp(*x, left, max_x);
  *y = std::clamp(*y, top, max_y);
}

LRESULT CALLBACK MascotOverlayWindow::WndProc(HWND window, UINT message,
                                               WPARAM wparam, LPARAM lparam) {
  MascotOverlayWindow* self = reinterpret_cast<MascotOverlayWindow*>(
      GetWindowLongPtrW(window, GWLP_USERDATA));
  if (message == WM_NCCREATE) {
    const auto* create =
        reinterpret_cast<const CREATESTRUCTW*>(lparam);
    self = static_cast<MascotOverlayWindow*>(create->lpCreateParams);
    self->window_ = window;
    SetWindowLongPtrW(window, GWLP_USERDATA,
                      reinterpret_cast<LONG_PTR>(self));
  }
  return self ? self->HandleMessage(message, wparam, lparam)
              : DefWindowProcW(window, message, wparam, lparam);
}

LRESULT MascotOverlayWindow::HandleMessage(UINT message, WPARAM wparam,
                                            LPARAM lparam) {
  switch (message) {
    case WM_PAINT:
      Paint();
      return 0;
    case WM_NCHITTEST: {
      // Only the drawn mascot and close control are interactive. Everywhere
      // else in the layered window must forward input to the app underneath.
      POINT cursor{GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
      ScreenToClient(window_, &cursor);
      const bool in_close = cursor.x >= 168 && cursor.x <= 200 &&
                            cursor.y >= 8 && cursor.y <= 42;
      const bool in_mascot = cursor.x >= 45 && cursor.x <= 165 &&
                             cursor.y >= 58 && cursor.y <= 190;
      return (in_close || in_mascot) ? HTCLIENT : HTTRANSPARENT;
    }
    case WM_ERASEBKGND:
      return 1;
    case WM_TIMER:
      InvalidateRect(window_, nullptr, FALSE);
      return 0;
    case WM_LBUTTONDOWN:
      drag_x_ = GET_X_LPARAM(lparam);
      drag_y_ = GET_Y_LPARAM(lparam);
      dragging_ = true;
      moved_ = false;
      SetCapture(window_);
      return 0;
    case WM_MOUSEMOVE:
      if (dragging_ && (wparam & MK_LBUTTON)) {
        POINT cursor{};
        GetCursorPos(&cursor);
        if (abs(cursor.x - (x_ + drag_x_)) > 4 ||
            abs(cursor.y - (y_ + drag_y_)) > 4) {
          moved_ = true;
        }
        if (moved_) {
          SetPhysicalPosition(cursor.x - drag_x_, cursor.y - drag_y_);
        }
      }
      return 0;
    case WM_LBUTTONUP: {
      if (!dragging_) return 0;
      ReleaseCapture();
      dragging_ = false;
      const int click_x = GET_X_LPARAM(lparam);
      const int click_y = GET_Y_LPARAM(lparam);
      if (!moved_ && click_x >= 170 && click_y <= 40) {
        Hide(true);
      } else if (!moved_) {
        OpenApplication();
      }
      return 0;
    }
    case WM_RBUTTONUP: {
      HMENU menu = CreatePopupMenu();
      AppendMenuW(menu, MF_STRING, 1, L"Open EduMate");
      AppendMenuW(menu, MF_STRING, 2, L"Hide character");
      POINT cursor{GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
      ClientToScreen(window_, &cursor);
      const UINT selected =
          TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON,
                         cursor.x, cursor.y, 0, window_, nullptr);
      DestroyMenu(menu);
      if (selected == 1) OpenApplication();
      if (selected == 2) Hide(true);
      return 0;
    }
    case WM_DESTROY:
      KillTimer(window_, 1);
      window_ = nullptr;
      return 0;
  }
  return DefWindowProcW(window_, message, wparam, lparam);
}

void MascotOverlayWindow::Paint() {
  PAINTSTRUCT paint{};
  HDC dc = BeginPaint(window_, &paint);
  DrawMascot(window_, dc, GetTickCount64() - animation_start_,
             mascot_name_, mascot_color_, captions_enabled_, is_arabic_,
             animate_, speech_, character_state_);
  EndPaint(window_, &paint);
}

void MascotOverlayWindow::OpenApplication() {
  if (!main_window_) return;
  ShowWindow(main_window_, SW_RESTORE);
  SetForegroundWindow(main_window_);
}
