/// draw_set_transform_like(cx, cy, sx, sy, rot_deg)
/// - cx,cy: pivot（回転/拡縮の中心）
/// - sx,sy: scale
/// - rot_deg: Z回転（度）
function draw_set_transform_like(_cx, _cy, _sx, _sy, _rot_deg) {
    // 回転はdegreeのままでOK（matrix_buildは度）
    var mat = matrix_build(_cx, _cy, 0, 0, 0, _rot_deg, _sx, _sy, 1);
    matrix_set(matrix_world, mat);
}

/// draw_reset_transform_like()
function draw_reset_transform_like() {
    matrix_set(matrix_world, matrix_build_identity());
}