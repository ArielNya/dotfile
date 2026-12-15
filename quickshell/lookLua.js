// Turns the look settings into the Lua table that hypr/hyprland.lua reads from look.lua.
// Values are clamped to whole numbers so nothing but numbers and booleans reach the Lua file.
function clampInt(v, lo, hi) {
    return Math.max(lo, Math.min(hi, Math.round(Number(v) || 0)));
}

function toLua(s) {
    return "return {\n"
        + "    gaps_in = " + clampInt(s.gapsIn, 0, 20) + ",\n"
        + "    gaps_out = " + clampInt(s.gapsOut, 0, 30) + ",\n"
        + "    rounding = " + clampInt(s.rounding, 0, 20) + ",\n"
        + "    border_size = " + clampInt(s.borderSize, 0, 5) + ",\n"
        + "    blur = " + (s.blur ? "true" : "false") + ",\n"
        + "}\n";
}

if (typeof module !== "undefined") module.exports = { toLua };
