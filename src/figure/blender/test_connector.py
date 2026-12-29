"""Self-test: talk to the Blender connector the way Claude Code does."""
import asyncio
import sys

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client


async def main():
    async with stdio_client(StdioServerParameters(command=sys.argv[1])) as (read, write), ClientSession(read, write) as session:
        await session.initialize()
        tools = [t.name for t in (await session.list_tools()).tools]
        assert "execute_blender_code" in tools, tools
        code = ("import figure_tools as ft\nimport bpy\nbpy.ops.click_joints.voorbeeld()\n"
                "result = ft.report(bpy.context.view_layer.objects.active)")
        answer = str((await session.call_tool("execute_blender_code", {"code": code})).content)
        print(len(tools), "tools;", answer)
        assert "watertight" in answer and "True" in answer.replace("true", "True")


asyncio.run(asyncio.wait_for(main(), 90))
