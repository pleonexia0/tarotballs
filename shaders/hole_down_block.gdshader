shader_type canvas_item;

// --- 颜色参数 ---
uniform vec4 base_color : source_color = vec4(0.95, 0.45, 0.55, 1.0); // 主色（如粉红）
uniform vec4 dot_color : source_color = vec4(0.85, 0.35, 0.45, 1.0);  // 波点颜色（通常比底色深或浅一点）
uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.15); // 条带阴影颜色

// --- 波点控制 ---
uniform float dot_density : hint_range(1.0, 20.0) = 8.0;   // 波点密度
uniform float dot_size : hint_range(0.01, 0.5) = 0.15;    // 波点大小
uniform float dot_randomness : hint_range(0.0, 1.0) = 0.4; // 随机偏移感

// --- 阴影与条带 ---
uniform float stripe_strength : hint_range(0.0, 1.0) = 0.3; // 条带阴影强度
uniform float bevel_size : hint_range(0.0, 0.2) = 0.05;     // 边缘圆润感阴影

// --- 螺丝装饰 ---
uniform bool show_screws = true;                           // 是否显示中心螺丝
uniform float screw_size : hint_range(0.01, 0.4) = 0.12;    // 螺丝大小 (加大了默认值)
uniform vec4 screw_color : source_color = vec4(1.0, 1.0, 1.0, 0.6); // 螺丝颜色 (更亮一点)

// 伪随机函数
vec2 hash22(vec2 p) {
    p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
    return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

void fragment() {
    vec2 uv = UV;
    vec3 final_rgb = base_color.rgb;
    
    // 1. 基础条带阴影 (从上到下的柔和渐变，模拟 Hole Down 的层次感)
    float stripe = smoothstep(0.4, 0.9, uv.y) * 0.15;
    final_rgb = mix(final_rgb, final_rgb * (1.0 - stripe_strength), stripe);
    
    // 2. 边缘倒角阴影 (Bevel)
    float edge = smoothstep(0.0, bevel_size, uv.x) * smoothstep(1.0, 1.0 - bevel_size, uv.x) *
                 smoothstep(0.0, bevel_size, uv.y) * smoothstep(1.0, 1.0 - bevel_size, uv.y);
    final_rgb = mix(final_rgb * 0.85, final_rgb, edge);

    // 3. 生成随机波点 (Voronoi/Grid Based)
    vec2 grid_uv = uv * dot_density;
    vec2 ipos = floor(grid_uv);
    vec2 fpos = fract(grid_uv);
    
    float dist = 1.0;
    // 检查相邻格子以实现平滑的随机波点
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 neighbor = vec2(float(x), float(y));
            // 增加随机偏移的可见性
            vec2 offset = hash22(ipos + neighbor) * dot_randomness;
            vec2 point = neighbor + offset + vec2(0.5);
            dist = min(dist, distance(fpos, point));
        }
    }
    
    // 应用波点颜色 (增加对比度和硬度)
    float dot_mask = smoothstep(dot_size, dot_size - 0.05, dist);
    // 这里的 0.8 是强度，让波点更清晰
    final_rgb = mix(final_rgb, dot_color.rgb, dot_mask * 0.8);

    // 4. 绘制中心螺丝 (十字或圆环感)
    if (show_screws) {
        vec2 center_uv = (uv - vec2(0.5)) * 2.0; // 归一化到 -1.0 到 1.0
        float d_screw = length(center_uv);
        
        // 螺丝外圈 (固定比例，不受 uv 缩放影响)
        float s_mask = smoothstep(screw_size * 2.0, screw_size * 2.0 - 0.05, d_screw);
        
        // 螺丝内部的“一”字槽
        float slot_h = smoothstep(0.08, 0.0, abs(center_uv.y)) * smoothstep(screw_size * 1.6, 0.0, abs(center_uv.x));
        float slot_v = smoothstep(0.08, 0.0, abs(center_uv.x)) * smoothstep(screw_size * 1.6, 0.0, abs(center_uv.y));
        float slots = max(slot_h, slot_v);
        
        vec3 s_final = mix(screw_color.rgb, screw_color.rgb * 0.3, slots);
        final_rgb = mix(final_rgb, s_final, s_mask);
    }

    COLOR = vec4(final_rgb, base_color.a);
}
