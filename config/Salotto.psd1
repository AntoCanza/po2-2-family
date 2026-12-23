@{
    # Il secondo monitor di Windows corrisponde all'uscita 1 di PoE 2 su questo PC.
    Monitor = '28E850'
    UscitaGioco = 1
    Desktop = '2560x1440'
    FrequenzaHz = 59.94

    # Queste preferenze restano memorizzate sul televisore.
    SteamLink = @{
        Video = 'Bilanciato'
        Fps = 59.94
        Codec = 'H.264'
        LimiteMbps = 30
        DecodificaHardware = $true
        LatenzaRidotta = $true
        Statistiche = $false
        Audio = 'Stereo'
        AscoltoWifiDirect = $false
    }

    # Solo voci grafiche della sezione DISPLAY. Gli identificativi restano sul PC.
    Grafica = @{
        renderer_type = 'DirectX12'
        fullscreen = 'false'
        borderless_windowed_fullscreen = 'true'
        maximize_window = 'false'
        framerate_limit_enabled = 'true'
        framerate_limit = '60'
        vsync_mode = 'Locked'
        triple_buffering = 'true'
        use_dynamic_resolution = 'true'
        dynamic_resolution_fps = '60'
        use_dynamic_particle_culling2 = 'true'
        upscale = 'NIS'
        upscale_resolution = 'UltraQuality'
        upscale_sharpness = '0.15'
        texture_quality = 'High'
        texture_filtering = '16'
        shadow_type = 'High'
        global_illumination_detail = '0'
        light_quality = '2'
        water_detail = '1'
        screenspace_effects = '2'
        screenspace_effects_resolution = '1'
        hdr = 'false'
    }
}
