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
 with (ROOT/'builds/validation/ravine-blender-mcp-stderr.log').open('w',encoding='utf-8') as errors:
  async with stdio_client(params,errlog=errors) as (read,write):
   async with ClientSession(read,write) as session:
    await session.initialize()
    code='import runpy\nrunpy.run_path('+repr(str(ROOT/'tools/asset_pipeline/build_ravine_bridge.py'))+',run_name="__main__")'
    if '--pack' in sys.argv:
     code='import bpy\nassert bpy.context.scene.get("automation_service")\nbpy.ops.file.pack_all()\nbpy.ops.wm.save_as_mainfile(filepath='+repr(str(ROOT/'art_sources/blender_work/ravine_bridge/mountain_pass.blend'))+')'
    response=await session.call_tool('execute_blender_code',{'code':code,'user_prompt':'Build original local Ravine Bridge visual kit from the approved local generator and downloaded CC0 material files. Save editable .blend and staged GLB; no cloud calls or uploads.'},read_timeout_seconds=timedelta(minutes=10))
    (ROOT/('asset_staging/ravine_bridge/mcp-pack-result.json' if '--pack' in sys.argv else 'asset_staging/ravine_bridge/mcp-build-result.json')).write_text(response.model_dump_json(indent=2),encoding='utf-8')
    for content in response.content:
     if getattr(content,'type','')=='text':
      print(content.text[-2000:]);assert not content.text.startswith('Error executing code:'),content.text
    assert not response.isError

if __name__=='__main__':asyncio.run(main())
