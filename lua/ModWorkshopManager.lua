ModWorkshopManager.MOD_DETAILS_URL = "https://api.modworkshop.net/mods/%s"
ModWorkshopManager.SBLT_MOD_ID = 58342
ModWorkshopManager.MOD_IDS_TO_MODS = {
    [14924] = "BeardLib",
    [24177] = "WeaponLib"
}

ModWorkshopManager.blt_orig_queue_download_mod = ModWorkshopManager.queue_download_mod
ModWorkshopManager._downloading_blt_mods = {}

function ModWorkshopManager:queue_download_mod(mod_id)
    local loc = managers.localization

	dohttpreq(string.format(self.MOD_DETAILS_URL, mod_id), function(response_data, http_id, request_info)
		self._requesting_updates = false

		if not request_info.querySucceeded or string.is_nil_or_empty(response_data) then
            managers.system_menu:show({
                title = loc:text("dialog_error_title"),
                text = loc:text("blt_mws_failed_to_fetch_details", {MOD_ID = mod_id}),
                button_list = {
                    {
                        callback_func = callback(self, self, "queue_download_blt_mod", mod_id),
                        text = loc:text("dialog_yes"),
                        cancel_button = false
                    },
                    {
                        text = loc:text("dialog_no"),
                        cancel_button = true
                   }
               }
           })
            return
		end

        local mod = json.decode(response_data)
        if not mod then
            return
        end

        -- Overrides mod, no need to do anything
        if mod.mod_type == "mod_overrides" or mod.mod_type == "mod_overrides_blobbed" then
            self:blt_orig_queue_download_mod(mod_id)
            return
        end

        self:queue_download_blt_mod(mod_id, mod)
	end)
end

function ModWorkshopManager:queue_download_blt_mod(mod_id, mod)
    local loc = managers.localization

    self._downloading_blt_mods[mod_id] = true

    -- Temporary until I change mws API to properly return all dependencies in mod.dependencies
    local deps = mod.instructs_template and mod.instructs_template.dependencies or nil

    if not deps or #deps == 0 then
        self:blt_orig_queue_download_mod(mod_id)
        return
    end

    if BLT.Mods:GetModByName(mod.name) then
        managers.system_menu:show({
            title = loc:text("dialog_warning_title"),
            text = loc:text("blt_mws_already_installed", {MOD = mod.name}),
            button_list = {
                {
                    callback_func = function()
                        self:queue_download_blt_mod_with_dependencies(mod_id, mod, deps)
                    end,
                    text = loc:text("dialog_yes"),
                    cancel_button = false
                },
                {
                    text = loc:text("dialog_no"),
                    cancel_button = true
                }
            }
        })
    else
        self:queue_download_blt_mod_with_dependencies(mod_id, mod, deps)
    end
end

function ModWorkshopManager:queue_download_blt_mod_with_dependencies(mod_id, mod, all_deps)
    local loc = managers.localization

    local non_opt_offsite = {}
    local deps = {}
    
    local non_opt_offsite_names = {}
    local deps_names = {}


    for _, dep in pairs(all_deps) do
        if not dep.optional and dep.mod_id ~= ModWorkshopManager.SBLT_MOD_ID 
            and not BLT.Mods:GetModByName(ModWorkshopManager.MOD_IDS_TO_MODS[dep.mod_id])
            and not BLT.Mods:GetModByName(dep.mod.name) then

            if mod.offsite then
                table.insert(non_opt_offsite, dep)
                table.insert(non_opt_offsite_names, dep.mod.name)
            else
                table.insert(deps, dep)
                table.insert(deps_names, dep.mod.name)
            end
        end
    end

    if #non_opt_offsite > 0 then
        managers.system_menu:show({
            title = loc:text("dialog_warning_title"),
            text = loc:text("blt_mws_dep_offsite", {MOD = mod.name, MODS = table.concat(non_opt_offsite_names, "\n")}),
            button_list = {
                {
                    callback_func = function()
                        self:queue_download_blt_mod_with_dependencies(mod_id,  mod, deps)
                    end,
                    text = loc:text("dialog_yes"),
                    cancel_button = true
                },
                {
                    text = loc:text("dialog_no"),
                    cancel_button = true
                }
            }
        })
    elseif #deps > 0 then
        managers.system_menu:show({
            title = loc:text("dialog_warning_title"),
            text =  loc:text("blt_mws_dep_desc", {MOD = mod.name, MODS = table.concat(deps_names, "\n")}),
            button_list = {
                {
                    text = loc:text("blt_mws_dep_install_with_deps"),
                    callback_func = function()
                        for _, mod in pairs(deps) do
                            self:queue_download_mod(mod.mod_id)
                        end
                        self:blt_orig_queue_download_mod(mod_id)
                    end,
                    cancel_button = false
                },
                {
                    text = loc:text("blt_mws_dep_install_without_deps"),
                    callback_func = callback(self, self, "blt_orig_queue_download_mod", mod_id)
                },
                {
                    text = loc:text("blt_mws_dep_abort"),
                    cancel_button = true
                }
            }
        })
    else
        self:blt_orig_queue_download_mod(mod_id)
    end
end

Hooks:PostHook(ModWorkshopManager,  "_on_mod_install_done", "blt_on_mod_install_done", function(self, download, res, mod_install)
    local mod_id = download.mod_id
    if self._downloading_blt_mods[mod_id] then
	    BLT.Mods:AddMod(mod_id, BLTModManager.Constants.mws_mods_directory .. mod_id .. "/")
    end
end)

Hooks:PostHook(ModWorkshopManager,  "remove_mod", "blt_remove_mod", function(self, mod_id)
    local mod = BLT.Mods:GetModByPath(BLTModManager.Constants.mws_mods_directory .. mod_id .. "/")
    if mod then
        BLT.Mods:RemoveMod(mod)
    end
end)