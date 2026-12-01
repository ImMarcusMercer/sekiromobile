"""Invoke the local, disposable Blender worker through the actual MCP protocol."""
import asyncio,os,sys
from datetime import timedelta
from pathlib import Path
from mcp import ClientSession,StdioServerParameters
from mcp.client.stdio import stdio_client

ROOT=Path(__file__).resolve().parents[2]

async def main():
 uvx=Path.home()/'AppData/Roaming/Python/Python314/Scripts/uvx.exe'
 params=StdioServerParameters(command=str(uvx),args=['--from','mcp-for-blender==2.3.3','mcp-for-blender','--host','127.0.0.1','--port','9876'],env=dict(os.environ,PYTHONUTF8='1',BLENDER_MCP_DISABLE_TELEMETRY='1'))
 with (ROOT/'builds/validation/maps-blender-mcp-stderr.log').open('w',encoding='utf-8') as errors:
  async with stdio_client(params,errlog=errors) as (read,write):
   async with ClientSession(read,write) as session:
    await session.initialize()
    names=['ember_rooftop','reed_field','celestial_court','ravine_bridge','echo_monastery','hunt_ground','chapter_lantern','chapter_pier','boundary_rocks','boundary_wall']
    if '--props' in sys.argv:names=['chapter_lantern','chapter_pier']
    for arg in sys.argv:
     if arg.startswith('--only='):names=arg.split('=',1)[1].split(',')
    if '--finish-sources' in sys.argv:names=['source-finalization']
    if '--shutdown' in sys.argv:names=['shutdown']
    for name in names:
     if name=='shutdown':
      code='import bpy\nassert bpy.context.scene.get("automation_service")\ndef stop_owned_worker():\n bpy.ops.wm.quit_blender()\n return None\nbpy.app.timers.register(stop_owned_worker,first_interval=1.0)'
     elif name=='source-finalization':
      code='import runpy\nrunpy.run_path('+repr(str(ROOT/'tools/asset_pipeline/finalize_map_sources.py'))+',run_name="__main__")'
     else:
      code='import runpy\nrunpy.run_path('+repr(str(ROOT/'tools/asset_pipeline/build_all_maps.py'))+',run_name="__main__",init_globals='+repr({"MAP_BUILD_FILTER":[name]})+')'
     assert name in ['ember_rooftop','reed_field','celestial_court','ravine_bridge','echo_monastery','hunt_ground','chapter_lantern','chapter_pier','boundary_rocks','boundary_wall','source-finalization','shutdown']
     response=await session.call_tool('execute_blender_code',{'code':code,'user_prompt':'Build one original local environment kit with cached CC0 materials. Save packed Blender source and separate quality GLBs. No cloud calls or uploads.'},read_timeout_seconds=timedelta(minutes=3))
     (ROOT/('asset_staging/maps_revision/mcp-'+name+'-result.json')).write_text(response.model_dump_json(indent=2),encoding='utf-8')
     for content in response.content:
      if getattr(content,'type','')=='text':
       print(content.text[-1200:],flush=True);assert not content.text.startswith('Error executing code:'),content.text
     assert not response.isError

if __name__=='__main__':asyncio.run(main())
