import Foundation
import MCP
import Testing

@testable import SbtShellMCP

@Test func toolCatalog_matchesExpectedContractSkeleton() throws {
  let tools = ToolCatalog.tools
  #expect(tools.count == 5)

  let names = Set(tools.map(\.name))
  #expect(names == ["new", "list", "dispatch", "logs", "stop"])

  for tool in tools {
    let meta = tool._meta?.fields
    #expect(meta?["execution"]?.objectValue?["taskSupport"]?.stringValue == "forbidden")
  }

  let dispatch = try tool(named: "dispatch", from: tools)
  let dispatchInput = dispatch.inputSchema.objectValue
  let required = dispatchInput?["required"]?.arrayValue?.compactMap(\.stringValue)
  #expect(required?.contains("commandBatch") == true)

  let dispatchProperties = dispatchInput?["properties"]?.objectValue
  let maxCapture = dispatchProperties?["maxCaptureCount"]?.objectValue
  #expect(maxCapture?["minimum"]?.intValue == 1)
  #expect(maxCapture?["maximum"]?.intValue == 200_000)

  let list = try tool(named: "list", from: tools)
  #expect(list.inputSchema.objectValue?["additionalProperties"]?.boolValue == false)

  let new = try tool(named: "new", from: tools)
  #expect(new.inputSchema.objectValue?["additionalProperties"]?.boolValue == false)
  #expect(
    new.outputSchema?.objectValue?["required"]?.arrayValue?.compactMap(\.stringValue)
      == ["sessionId", "created", "status", "lastLines"]
  )

  let logs = try tool(named: "logs", from: tools)
  #expect(logs.inputSchema.objectValue?["additionalProperties"]?.boolValue == false)
  #expect(logs.outputSchema?.objectValue?["required"]?.arrayValue?.compactMap(\.stringValue) == ["lines"])

  let stop = try tool(named: "stop", from: tools)
  #expect(stop.inputSchema.objectValue?["additionalProperties"]?.boolValue == false)
  #expect(
    stop.outputSchema?.objectValue?["required"]?.arrayValue?.compactMap(\.stringValue)
      == ["sessionId", "hadSession", "stopped"]
  )
}

@Test func pklContract_containsCoreServerInfo() throws {
  let contents = try String(contentsOfFile: "sbt-shell-mcp-api.pkl", encoding: .utf8)
  #expect(contents.contains("version = \"0.2.0\""))
  #expect(contents.contains("name = \"tmux-sbt MCP Server Contract\""))
  #expect(contents.contains("title = \"tmux-sbt MCP Server\""))
  #expect(!contents.contains("tasks = new mcp.TasksCapability"))

  let requiredSnippets = [
    "listChanged = true",
    "name = \"new\"",
    "name = \"list\"",
    "name = \"dispatch\"",
    "name = \"logs\"",
    "name = \"stop\"",
    "minimum = 1",
    "maximum = 200000",
    "required = new Listing<String> { \"commandBatch\" }",
    "\"session_missing\"",
    "additionalProperties = false",
  ]

  for snippet in requiredSnippets {
    #expect(contents.contains(snippet))
  }
}

fileprivate func tool(named name: String, from tools: [Tool]) throws -> Tool {
  guard let tool = tools.first(where: { $0.name == name }) else {
    throw ContractTestError.missingTool(name)
  }
  return tool
}

fileprivate enum ContractTestError: Error {
  case missingTool(String)
}
