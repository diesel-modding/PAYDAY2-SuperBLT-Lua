-- Add additional mod types
ModWorkshopBaseModsPage.MOD_TYPES = {
    "mod_overrides",
    "mod_overrides_blobbed",
    "blt",
    "beardlib"
}

-- Allow almost all tags and categories
ModWorkshopBaseModsPage.BLOCKED_TAGS = {
	56, -- Template
	50, -- PDMOD
}
ModWorkshopBaseModsPage.BLOCKED_CATEGORIES = {
	[448] = true, -- Non-functional mods
}