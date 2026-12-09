--[[
    BiS Journey – Locales/deDE.lua
    German overrides. Keys missing here fall back to enUS.
]]
if GetLocale() ~= "deDE" then
    return
end
local _, ns = ...
local L = ns.L

L["SKELETON_NOTICE"] = "Grundgerüst – die Benutzeroberfläche ist noch nicht implementiert."
L["STATUS_LINE"] = "Version %s · Daten %s · %d Builds · %d Gegenstände · %d Instanzen"
L["HELP_HEADER"] = "Befehle:"
L["HELP_TOGGLE"] = "/bis – BiS-Journey-Fenster öffnen oder schließen"
L["HELP_NEXT"] = "/bis next – nächsten empfohlenen Schritt anzeigen"
L["HELP_DEBUG"] = "/bis debug – Debug-Ausgaben umschalten"
L["HELP_VERSION"] = "/bis version – Version und Datenstand anzeigen"
L["DEBUG_ON"] = "Debug-Ausgaben aktiviert."
L["DEBUG_OFF"] = "Debug-Ausgaben deaktiviert."
L["COMPARTMENT_TOOLTIP"] = "Klicken, um BiS Journey zu öffnen."

_G.BINDING_NAME_BISJOURNEY_TOGGLE = "BiS Journey öffnen / schließen"
_G.BINDING_NAME_BISJOURNEY_NEXTSTEP = "Nächsten Schritt anzeigen"
_G.BINDING_NAME_BISJOURNEY_INSTANCE = "Beute der aktuellen Instanz anzeigen"
