import MCP

enum ToolCatalog {
  private static let executionMeta = Metadata(additionalFields: [
    "execution": .object([
      "taskSupport": "forbidden"
    ])
  ])

  static let tools: [Tool] = [
    Tool(
      name: "new",
      title: "Ensure Sbt Session",
      description: "Ensure a tmux session exists and start sbt once for a warm sbt runtime.",
      inputSchema: .object([
        "type": "object",
        "description": "Ensure a tmux session exists and sbt is started once.",
        "properties": .object([
          "sessionId": .object([
            "type": "string",
            "pattern": "^[A-Za-z0-9_.-]{1,64}$",
            "default": "sbt-main",
          ]),
          "workdir": .object(["type": "string"]),
          "startupCommand": .object([
            "type": "string",
            "default": "sbt",
          ]),
          "waitForPrompt": .object([
            "type": "boolean",
            "default": true,
          ]),
          "promptRegex": .object([
            "type": "string",
            "default": "sbt:[^>]*>",
          ]),
          "bootstrapTimeoutSec": .object([
            "type": "integer",
            "minimum": 5,
            "maximum": 1800,
            "default": 180,
          ]),
        ]),
        "additionalProperties": false,
      ]),
      annotations: .init(
        title: "Ensure Sbt Session",
        readOnlyHint: false,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: false
      ),
      outputSchema: .object([
        "type": "object",
        "properties": .object([
          "sessionId": .object(["type": "string"]),
          "created": .object(["type": "boolean"]),
          "status": .object([
            "type": "string",
            "enum": ["ready", "starting", "error"],
          ]),
          "paneCommand": .object(["type": "string"]),
          "panePid": .object(["type": "integer"]),
          "lastLines": .object([
            "type": "array",
            "items": .object(["type": "string"]),
          ]),
        ]),
        "required": ["sessionId", "created", "status", "lastLines"],
        "additionalProperties": false,
      ]),
      _meta: executionMeta
    ),
    Tool(
      name: "list",
      title: "List Sbt Sessions",
      description: "List tmux sessions that can be used as warm sbt runtimes.",
      inputSchema: .object([
        "type": "object",
        "properties": .object([
          "tailLines": .object([
            "type": "integer",
            "minimum": 1,
            "maximum": 40,
            "default": 5,
          ])
        ]),
        "additionalProperties": false,
      ]),
      annotations: .init(
        title: "List Sbt Sessions",
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: false
      ),
      outputSchema: .object([
        "type": "object",
        "properties": .object([
          "sessions": .object([
            "type": "array",
            "items": .object([
              "type": "object",
              "properties": .object([
                "sessionId": .object(["type": "string"]),
                "paneCommand": .object(["type": "string"]),
                "isSbtProcess": .object(["type": "boolean"]),
                "promptReady": .object(["type": "boolean"]),
                "lastLines": .object([
                  "type": "array",
                  "items": .object(["type": "string"]),
                ]),
              ]),
              "required": ["sessionId", "isSbtProcess", "promptReady", "lastLines"],
              "additionalProperties": false,
            ]),
          ]),
          "count": .object([
            "type": "integer",
            "minimum": 0,
          ]),
        ]),
        "required": ["sessions", "count"],
        "additionalProperties": false,
      ]),
      _meta: executionMeta
    ),
    Tool(
      name: "dispatch",
      title: "Dispatch Sbt Command",
      description: "Send an sbt command batch to tmux and parse success/error markers.",
      inputSchema: .object([
        "type": "object",
        "description": "Send a semicolon-separated sbt command batch into the warm runtime.",
        "properties": .object([
          "sessionId": .object([
            "type": "string",
            "pattern": "^[A-Za-z0-9_.-]{1,64}$",
            "default": "sbt-main",
          ]),
          "commandBatch": .object([
            "type": "string",
            "description": "Example: reload; compile; testOnly com.example.UnitSpec",
          ]),
          "maxCaptureCount": .object([
            "type": "integer",
            "description": "Maximum captured output characters to return.",
            "minimum": 1,
            "maximum": 200000,
            "default": 5000,
          ]),
        ]),
        "required": ["commandBatch"],
        "additionalProperties": false,
      ]),
      annotations: .init(
        title: "Dispatch Sbt Command",
        readOnlyHint: false,
        destructiveHint: false,
        idempotentHint: false,
        openWorldHint: false
      ),
      outputSchema: .object([
        "type": "object",
        "properties": .object([
          "exitState": .object([
            "type": "string",
            "enum": ["success", "error", "timeout", "session_missing"],
          ]),
          "durationMs": .object(["type": "integer"]),
          "outputTail": .object([
            "type": "array",
            "items": .object(["type": "string"]),
          ]),
        ]),
        "required": ["exitState", "durationMs", "outputTail"],
        "additionalProperties": false,
      ]),
      _meta: executionMeta
    ),
    Tool(
      name: "logs",
      title: "Capture Session Output",
      description: "Capture recent tmux pane output with a character cap.",
      inputSchema: .object([
        "type": "object",
        "properties": .object([
          "sessionId": .object([
            "type": "string",
            "pattern": "^[A-Za-z0-9_.-]{1,64}$",
            "default": "sbt-main",
          ]),
          "maxCaptureCount": .object([
            "type": "integer",
            "description": "Maximum captured output characters to return.",
            "minimum": 1,
            "maximum": 200000,
            "default": 5000,
          ]),
        ]),
        "additionalProperties": false,
      ]),
      annotations: .init(
        title: "Capture Session Output",
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: false
      ),
      outputSchema: .object([
        "type": "object",
        "properties": .object([
          "lines": .object([
            "type": "array",
            "items": .object(["type": "string"]),
          ])
        ]),
        "required": ["lines"],
        "additionalProperties": false,
      ]),
      _meta: executionMeta
    ),
    Tool(
      name: "stop",
      title: "Stop Sbt Session",
      description: "Stop the tmux session backing the warm sbt runtime.",
      inputSchema: .object([
        "type": "object",
        "properties": .object([
          "sessionId": .object([
            "type": "string",
            "pattern": "^[A-Za-z0-9_.-]{1,64}$",
            "default": "sbt-main",
          ]),
          "force": .object([
            "type": "boolean",
            "default": false,
          ]),
        ]),
        "additionalProperties": false,
      ]),
      annotations: .init(
        title: "Stop Sbt Session",
        readOnlyHint: false,
        destructiveHint: true,
        idempotentHint: true,
        openWorldHint: false
      ),
      outputSchema: .object([
        "type": "object",
        "properties": .object([
          "sessionId": .object(["type": "string"]),
          "hadSession": .object(["type": "boolean"]),
          "stopped": .object(["type": "boolean"]),
        ]),
        "required": ["sessionId", "hadSession", "stopped"],
        "additionalProperties": false,
      ]),
      _meta: executionMeta
    ),
  ]
}
