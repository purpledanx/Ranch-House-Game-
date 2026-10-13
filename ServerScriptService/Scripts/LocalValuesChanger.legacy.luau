-- Bootstrap table-based shared state and its read-only client replication.
-- This replaces the old Value-object copying loop.
require(game:GetService("ServerScriptService"):WaitForChild("ServerDataManager"))
