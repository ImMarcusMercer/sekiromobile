"""Start a disposable loopback Blender MCP scene. Never loads the user's .blend."""
from pathlib import Path
import bpy
import importlib.util
import os

addon = Path(os.environ['APPDATA'])/'Blender Foundation/Blender/4.2/scripts/addons/blender_mcp.py'
spec = importlib.util.spec_from_file_location('blender_mcp_automation_service',addon)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
module.register()
# Optional cloud integrations remain disabled, and telemetry is opt-in/off.
for prop in ['blendermcp_use_tripo','blendermcp_use_hyper3d','blendermcp_use_meshy','blendermcp_use_sketchfab','blendermcp_use_polyhaven']:
    if hasattr(bpy.context.scene,prop): setattr(bpy.context.scene,prop,False)
service = module.BlenderMCPServer(host='127.0.0.1',port=9876)
service.start()
bpy.context.scene['automation_service'] = 'Disposable factory scene; local-only; no cloud generation'
print('AUTOMATION_BLENDER_READY 127.0.0.1:9876',flush=True)
# Keep Blender's event/timer loop servicing MCP requests without a visible window.
bpy.app.driver_namespace['mortal_blade_mcp_service'] = service

def exit_when_requested():
    stop = Path(__file__).resolve().parents[2]/'asset_staging/stop_blender_service'
    if stop.exists():
        service.stop()
        bpy.ops.wm.quit_blender()
        return None
    return .5

bpy.app.timers.register(exit_when_requested,first_interval=.5,persistent=True)
