import std::io;
import std::core::mem;
import std::core::dstring;
import std::io::file;

struct Vector2 {
    float x;
    float y;
}

extern fn void dag_viewer_init(float w, float h, char* ptr, usz size);
extern fn void dag_viewer_drag(float dx, float dy);
extern fn void dag_viewer_zoom(float x, float y, bool direction);
extern fn void dag_viewer_click(float x, float y);
extern fn void dag_viewer_hover(float x, float y);
extern fn void dag_viewer_highlight_bicone(char* ptr, usz len);

extern fn void init_window(int width, int height, char*) @cname("InitWindow");
extern fn bool window_should_close() @cname("WindowShouldClose");
extern fn void close_window() @cname("CloseWindow");
extern fn void set_target_fps(int fps) @cname("SetTargetFPS");
extern fn void draw_circle(int x, int y, float radius, uint colour) @cname("DrawCircle");
extern fn void draw_rectangle(int x, int y, int w, int h, uint colour) @cname("DrawRectangle");
extern fn void draw_line(int x1, int y1, int x2, int y2, uint colour) @cname("DrawLine");
extern fn void draw_text(char* s, int x, int y, int size, uint colour) @cname("DrawText");
extern fn void end_drawing() @cname("EndDrawing");
extern fn Vector2 get_mouse_position() @cname("GetMousePosition");
extern fn bool is_mouse_button_pressed(int button) @cname("IsMouseButtonPressed");
extern fn bool is_mouse_button_released(int button) @cname("IsMouseButtonReleased");
extern fn Vector2 get_mouse_delta() @cname("GetMouseDelta");
extern fn float get_mouse_wheel_move() @cname("GetMouseWheelMove");
extern fn void set_config_flags(int flag) @cname("SetConfigFlags");

fn uint bswap32(uint x) {
    return ((x & 0x000000FF) << 24)
         | ((x & 0x0000FF00) << 8)
         | ((x & 0x00FF0000) >> 8)
         | ((x & 0xFF000000) >> 24);
}

fn void fill_circ(float x, float y, float radius, uint c) @export("js_fill_circ") {
  draw_circle((int)x, (int)y, radius, bswap32(c));
}

fn void js_follow_link() @export("js_follow_link") {}

fn void js_log(char* ptr, usz len) @export("js_log") {
    io::printfn("%s", ptr);
}

fn void js_fill_rect(float x, float y, float w, float h, uint c) @export("js_fill_rect") {
  draw_rectangle((int)x, (int)y, (int)w, (int)h, bswap32(c));
}

fn void js_fill_line(float x1, float y1, float x2, float y2, uint c, float width) @export("js_fill_line") {
  draw_line((int)x1, (int)y1, (int)x2, (int)y2, bswap32(c));
}

fn void js_fill_string(float x, float y, char* s, usz len, uint c, float size) @export("js_fill_string") {
  String msg = (String)s[0 .. (usz)len-1];
  DString ds = dstring::new(mem, msg);
  defer ds.free();

  ds.append_char('\0');

  draw_text(ds.str_view().ptr, (int)x, (int)y, (int)size, bswap32(c));
}

fn int main(String[] args) {
    if (args.len != 2) {
        io::printn("Please provide path to a dotfile");
        return 1;
    }
    
    String dot_src = (String)file::load(mem, args[1])!!;
    defer free(dot_src);

    int width = 1600;
    int height = 900;
    Vector2 mouse_pos; 
    bool mouse_is_down = false;

    set_config_flags(0x00000020);
    init_window(width, height, "dv");
    set_target_fps(60);

    dag_viewer_init((float)width, (float)height, dot_src, dot_src.len);

    while (!window_should_close()) {
        mouse_pos = get_mouse_position();
        if (is_mouse_button_pressed(0)){
            mouse_is_down = true;
            dag_viewer_click(mouse_pos.x, mouse_pos.y);
        }

        if (is_mouse_button_released(0)){
            mouse_is_down = false;
        }

        if (mouse_is_down) {
          Vector2 delta_mouse = get_mouse_delta();
          dag_viewer_drag(0 - delta_mouse.x, 0 - delta_mouse.y);
        }

        float delta_wheel = get_mouse_wheel_move();
        if (delta_wheel) {
          bool direction = delta_wheel < 0;
          dag_viewer_zoom(mouse_pos.x, mouse_pos.y, direction);
        }

        if (!mouse_is_down) {
            dag_viewer_hover(mouse_pos.x, mouse_pos.y);
        }

        end_drawing();
    }
    close_window();

    return 0;
}
