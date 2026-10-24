const CosmeticInfo = @This();
const std = @import("std");
const pb = @import("proto").pb;
const Assets = @import("../data/Assets.zig");

const Allocator = std.mem.Allocator;

pub const data_path = "cosmetic_info";

role_skins: []i32 = &.{},
phantom_skins: []i32 = &.{},
fly_skins: []i32 = &.{},
weapon_skins: []i32 = &.{},
ornaments: []i32 = &.{},
viewed_ornaments: []i32 = &.{},

pub fn intList(items: []const i32, arena: Allocator) !std.ArrayList(i32) {
    var list: std.ArrayList(i32) = .empty;
    try list.ensureTotalCapacity(arena, items.len);
    for (items) |id| {
        if (id == 0) continue;
        list.appendAssumeCapacity(id);
    }
    return list;
}

pub fn has(items: []const i32, id: i32) bool {
    if (id == 0) return true;
    for (items) |item| {
        if (item == id) return true;
    }
    return false;
}

pub fn isEmpty(info: CosmeticInfo) bool {
    return info.role_skins.len == 0 and
        info.phantom_skins.len == 0 and
        info.fly_skins.len == 0 and
        info.weapon_skins.len == 0 and
        info.ornaments.len == 0 and
        info.viewed_ornaments.len == 0;
}

pub fn addDefaults(cosmetics: *CosmeticInfo, gpa: Allocator, assets: *const Assets) !void {
    var role_skins: std.ArrayListUnmanaged(i32) = .empty;
    var phantom_skins: std.ArrayListUnmanaged(i32) = .empty;
    var fly_skins: std.ArrayListUnmanaged(i32) = .empty;
    var weapon_skins: std.ArrayListUnmanaged(i32) = .empty;
    var ornaments: std.ArrayListUnmanaged(i32) = .empty;
    var viewed_ornaments: std.ArrayListUnmanaged(i32) = .empty;

    for (assets.tables.fly_skin_config.items) |info| {
        try fly_skins.append(gpa, info.Id);
        try phantom_skins.append(gpa, info.Id);
    }

    for (assets.tables.role_skin.items) |info| {
        try role_skins.append(gpa, info.Id);
        try phantom_skins.append(gpa, info.Id);
    }

    for (assets.tables.weapon_skin.items) |info| {
        if (info.HideInSkinView) continue;
        try weapon_skins.append(gpa, info.Id);
        try phantom_skins.append(gpa, info.Id);
    }

    for (assets.tables.ornament.items) |info| {
        if (info.HideInUi) continue;
        try ornaments.append(gpa, info.Id);
        try phantom_skins.append(gpa, info.Id);
        try viewed_ornaments.append(gpa, info.Id);
        for (info.ItemAccess) |id| {
            try phantom_skins.append(gpa, id);
            try viewed_ornaments.append(gpa, id);
        }
    }

    for (assets.tables.phantom_item.items) |info| {
        if (info.ParentMonsterId != 0) {
            try phantom_skins.append(gpa, info.ItemId);
        }
    }

    cosmetics.role_skins = try role_skins.toOwnedSlice(gpa);
    cosmetics.phantom_skins = try phantom_skins.toOwnedSlice(gpa);
    cosmetics.fly_skins = try fly_skins.toOwnedSlice(gpa);
    cosmetics.weapon_skins = try weapon_skins.toOwnedSlice(gpa);
    cosmetics.ornaments = try ornaments.toOwnedSlice(gpa);
    cosmetics.viewed_ornaments = try viewed_ornaments.toOwnedSlice(gpa);
}

pub fn ensureDefaultPhantomSkins(info: *CosmeticInfo, gpa: Allocator, assets: *const Assets) !bool {
    var changed = false;
    var phantom_skins: std.ArrayListUnmanaged(i32) = .empty;
    errdefer phantom_skins.deinit(gpa);

    try phantom_skins.appendSlice(gpa, info.phantom_skins);
    for (assets.tables.phantom_item.items) |item| {
        if (item.ParentMonsterId == 0 or has(phantom_skins.items, item.ItemId)) continue;
        try phantom_skins.append(gpa, item.ItemId);
        changed = true;
    }

    if (!changed) {
        phantom_skins.deinit(gpa);
        return false;
    }

    if (info.phantom_skins.len != 0) gpa.free(info.phantom_skins);
    info.phantom_skins = try phantom_skins.toOwnedSlice(gpa);
    return true;
}

/// Merge every cosmetic the loaded asset tables describe into an existing save.
/// A save written by an older game version only lists the ids that existed back
/// then, so skins and ornaments shipped with a patch stay invisible until they
/// are added here. Returns whether anything changed.
pub fn ensureAllCosmetics(info: *CosmeticInfo, gpa: Allocator, assets: *const Assets) !bool {
    var changed = false;

    if (try mergeList(gpa, &info.role_skins, assets.tables.role_skin.items, idOf, keepAll)) changed = true;
    if (try mergeList(gpa, &info.fly_skins, assets.tables.fly_skin_config.items, idOf, keepAll)) changed = true;
    if (try mergeList(gpa, &info.weapon_skins, assets.tables.weapon_skin.items, idOf, skipHiddenWeaponSkin)) changed = true;
    if (try mergeList(gpa, &info.ornaments, assets.tables.ornament.items, idOf, skipHiddenOrnament)) changed = true;
    if (try mergeList(gpa, &info.phantom_skins, assets.tables.phantom_item.items, phantomItemId, skipNonPhantom)) changed = true;

    // Ornaments expose one unlock item per accessory; register those ids too so
    // the ornament view lists them the way a freshly created save does.
    for (assets.tables.ornament.items) |ornament| {
        if (ornament.HideInUi) continue;
        for (ornament.ItemAccess) |id| {
            if (try mergeOne(gpa, &info.viewed_ornaments, id)) changed = true;
        }
        if (try mergeOne(gpa, &info.viewed_ornaments, ornament.Id)) changed = true;
    }

    return changed;
}

fn idOf(entry: anytype) i32 {
    return entry.Id;
}

fn phantomItemId(entry: anytype) i32 {
    return entry.ItemId;
}

fn keepAll(entry: anytype) bool {
    _ = entry;
    return false;
}

fn skipHiddenWeaponSkin(entry: anytype) bool {
    return entry.HideInSkinView;
}

fn skipHiddenOrnament(entry: anytype) bool {
    return entry.HideInUi;
}

fn skipNonPhantom(entry: anytype) bool {
    return entry.ParentMonsterId == 0;
}

fn mergeOne(gpa: Allocator, target: *[]i32, id: i32) !bool {
    if (id == 0 or has(target.*, id)) return false;

    const merged = try gpa.alloc(i32, target.len + 1);
    errdefer gpa.free(merged);

    @memcpy(merged[0..target.len], target.*);
    merged[target.len] = id;

    if (target.len != 0) gpa.free(target.*);
    target.* = merged;
    return true;
}

/// Append every id from `entries` that `target` does not already hold.
fn mergeList(
    gpa: Allocator,
    target: *[]i32,
    entries: anytype,
    comptime id_fn: anytype,
    comptime skip_fn: anytype,
) !bool {
    var merged: std.ArrayListUnmanaged(i32) = .empty;
    errdefer merged.deinit(gpa);

    try merged.appendSlice(gpa, target.*);
    var added = false;

    for (entries) |entry| {
        if (skip_fn(entry)) continue;

        const id = id_fn(entry);
        if (id == 0 or has(merged.items, id)) continue;

        try merged.append(gpa, id);
        added = true;
    }

    if (!added) {
        merged.deinit(gpa);
        return false;
    }

    if (target.len != 0) gpa.free(target.*);
    target.* = try merged.toOwnedSlice(gpa);
    return true;
}

pub fn deinit(info: CosmeticInfo, gpa: Allocator) void {
    std.zon.parse.free(gpa, info);
}
