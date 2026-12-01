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
 with (ROOT/'builds/validation/maps-pass2-blender-mcp-stderr.log').open('w',encoding='utf-8') as errors:
  async with stdio_client(params,errlog=errors) as (read,write):
   async with ClientSession(read,write) as session:
    await session.initialize()
    names=['terrain','mountain_rings','susuki','pine','maple','blossom','sacred_tree','bamboo','temple_hall','village_house','ruined_house','castle_keep','covered_walk','shrine_hall','gorge','waystone','lantern','island','broken_fence','pedestal']
    for arg in sys.argv:
     if arg.startswith('--only='):names=arg.split('=',1)[1].split(',')
    if '--finish-sources' in sys.argv:names=['source-finalization']
    if '--shutdown' in sys.argv:names=['shutdown']
    if '--audit-sources' in sys.argv:names=['source-audit']
    for name in names:
     if name=='shutdown':
      code='import bpy\nassert bpy.context.scene.get("automation_service")\ndef stop_owned_worker():\n bpy.ops.wm.quit_blender()\n return None\nbpy.app.timers.register(stop_owned_worker,first_interval=1.0)'
     elif name=='source-audit':
      code='import runpy\nrunpy.run_path('+repr(str(ROOT/'tools/asset_pipeline/audit_maps_pass2_sources.py'))+',run_name="__main__")'
     elif name=='source-finalization':
      code='import runpy\nrunpy.run_path('+repr(str(ROOT/'tools/asset_pipeline/finalize_maps_pass2_sources.py'))+',run_name="__main__")'
     else:
      code='import runpy\nrunpy.run_path('+repr(str(ROOT/'tools/asset_pipeline/build_maps_pass2.py'))+',run_name="__main__",init_globals='+repr({"PASS2_MODULES":[name]})+')'
     assert name in ['terrain','mountain_rings','susuki','pine','maple','blossom','sacred_tree','bamboo','temple_hall','village_house','ruined_house','castle_keep','covered_walk','shrine_hall','gorge','waystone','lantern','island','broken_fence','pedestal','source-finalization','source-audit','shutdown']
     response=await session.call_tool('execute_blender_code',{'code':code,'user_prompt':'Build one original local environment kit with cached CC0 materials. Save packed Blender source and separate quality GLBs. No cloud calls or uploads.'},read_timeout_seconds=timedelta(minutes=3))
     (ROOT/('asset_staging/maps_pass2/mcp-'+name+'-result.json')).write_text(response.model_dump_json(indent=2),encoding='utf-8')
     for content in response.content:
      if getattr(content,'type','')=='text':
       print(content.text[-1200:],flush=True);assert not content.text.startswith('Error executing code:'),content.text
     assert not response.isError

if __name__=='__main__':asyncio.run(main())
