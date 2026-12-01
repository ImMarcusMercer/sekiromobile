"""Read-only MCP connectivity test; never calls execute code, uploads or generation."""
import asyncio
import json
import os
from pathlib import Path
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

ROOT = Path(__file__).resolve().parents[2]


async def probe(name, command, args):
    result = {'server':name,'transport':'stdio','tools':[],'initialization':'pending'}
    try:
        params = StdioServerParameters(command=str(command),args=args,env=dict(os.environ,PYTHONUTF8='1'))
        with (ROOT/f'builds/validation/3d-{name}-mcp-stderr.log').open('w',encoding='utf-8') as errors:
            async with stdio_client(params,errlog=errors) as (read,write):
                async with ClientSession(read,write) as session:
                    await session.initialize()
                    listing = await session.list_tools()
                    result['initialization'] = 'PASS'
                    result['tools'] = [{'name':tool.name,'input_schema':tool.inputSchema} for tool in listing.tools]
                    if name == 'blender':
                        # Inspect only. Do not execute Python during connectivity validation.
                        response = await session.call_tool('get_scene_info',{})
                        result['scene_inspection'] = response.model_dump(mode='json')
                        scene_text = '\n'.join(getattr(block,'text','') for block in response.content)
                        result['scene_connection'] = 'FAILED' if response.isError or scene_text.lower().startswith(('error','failed')) else 'PASS'
                    else:
                        balance = next((tool.name for tool in listing.tools if tool.name in ['balance','tripo_balance']),None)
                        if balance:
                            response = await session.call_tool(balance,{})
                            text = '\n'.join(getattr(block,'text','') for block in response.content)
                            # Never persist credentials/account identifiers, even if a CLI prints them.
                            result['account_status'] = 'AUTHENTICATION_REQUIRED' if any(word in text.lower() for word in ['login','log in','api key','unauth','not authenticated']) else 'BALANCE_CALL_ERROR' if response.isError else 'READ_ONLY_BALANCE_AVAILABLE'
                        else: result['account_status'] = 'Balance tool not exposed; authentication not verified'
    except Exception as error:
        result['initialization'] = 'FAILED'
        result['error_type'] = type(error).__name__
    return result


async def main():
    home = Path.home()
    blender = await probe('blender',home/'AppData/Roaming/Python/Python314/Scripts/uvx.exe',
                          ['--from','mcp-for-blender==2.3.3','mcp-for-blender','--host','127.0.0.1','--port','9876'])
    tripo = await probe('tripo','C:/Program Files/nodejs/node.exe',
                        [str(home/'AppData/Roaming/npm/node_modules/tripo-cli/dist/cli.js'),'mcp'])
    output = ROOT/'asset_staging/inspections/mcp-connectivity.json'
    output.write_text(json.dumps({'available_to_current_chat':False,'probes':[blender,tripo],
        'note':'Direct protocol smoke probes; restart Codex to expose registered tools to a new session. No generation/upload tools were called.'},indent=2),encoding='utf-8')
    for entry in [blender,tripo]:
        print(entry['server'],entry['initialization'],'tools:',[tool['name'] for tool in entry['tools']],entry.get('account_status',''))
        if entry['server'] == 'blender': print('Blender scene connection:',entry.get('scene_connection','FAILED'))


if __name__ == '__main__': asyncio.run(main())
