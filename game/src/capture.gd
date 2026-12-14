extends RefCounted

func snap(g,name):
    for frame in 6:
        g.render_frame(.016)
        await RenderingServer.frame_post_draw
    var folder=ProjectSettings.globalize_path("res://../preview/")
    var result=g.get_viewport().get_texture().get_image().save_png(folder+name+".png")
    if result!=OK:push_error("Unable to save "+name)

func run(g,tester):
    if tester!="preview":return
    g.ui.title_clock=2.
    await snap(g,"title")
    g.set_mode("levels")
    await snap(g,"levels")
    for stage in range(1,5):
        g.start(stage)
        for i in 145:
            g.sim.tick(Vector2.UP)
            g.render_frame(1./120.)
        await snap(g,"stage"+str(stage))
