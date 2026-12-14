extends SceneTree

func _init():
    var fp=FileAccess.open("res://../windows/Godot-licenses.txt",FileAccess.WRITE)
    fp.store_line("Godot Engine")
    fp.store_line(Engine.get_license_text())
    for item in Engine.get_copyright_info():
        fp.store_line("")
        fp.store_line(item.name)
        for part in item.parts:
            fp.store_line("    "+part.license)
            for entry in part.copyright:
                fp.store_line("    "+entry)
    for title in Engine.get_license_info():
        fp.store_line("\n"+title+"\n")
        fp.store_line(Engine.get_license_info()[title])
    fp.close()
    quit()
