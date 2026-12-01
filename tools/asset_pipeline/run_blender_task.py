"""Submit the reviewed pilot task to the disposable local MCP Blender only."""
import asyncio
import json
import os
from pathlib import Path
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

ROOT=Path(__file__).resolve().parents[2]


async def main():
    uvx=Path.home()/'AppData/Roaming/Python/Python314/Scripts/uvx.exe'
    params=StdioServerParameters(command=str(uvx),args=['--from','mcp-for-blender==2.3.3','mcp-for-blender','--host','127.0.0.1','--port','9876'],env=dict(os.environ,PYTHONUTF8='1'))
    with (ROOT/'builds/validation/3d-blender-task-stderr.log').open('w',encoding='utf-8') as errors:
        async with stdio_client(params,errlog=errors) as (read,write):
            async with ClientSession(read,write) as session:
                await session.initialize()
                task=ROOT/'tools/asset_pipeline/build_guardian_pilot.py'
                code='import runpy\nrunpy.run_path('+repr(str(task))+', run_name="__main__")'
                response=await session.call_tool('execute_blender_code',{'code':code,'user_prompt':'Build the staged local Female Warrior Low-only pilot in the disposable factory scene. No cloud operations or campaign promotion.'})
                (ROOT/'asset_staging/inspections/blender-task-result.json').write_text(response.model_dump_json(indent=2),encoding='utf-8')
                print('MCP pilot task error:',bool(response.isError))
                for content in response.content:
                    if getattr(content,'type','') == 'text':
                        print(content.text[-1800:])
                        assert not content.text.startswith('Error executing code:'),'Blender returned a task failure'
                assert not response.isError,'MCP tool returned an error'


if __name__ == '__main__': asyncio.run(main())
