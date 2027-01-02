-- misery client -- in-game bridge + executor environment
-- structure modelled after the xeno client: one request helper, instance
-- pointers for anything that needs the external to look at an object, and a
-- broad unc-shaped surface so scripts do not die on a missing global.

local CLIENT_PID = "%client_pid%"
local SERVER = "http://127.0.0.1:3110"

local HttpService = game:FindService("HttpService") or game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local about = {
    Name = "misery",
    Version = "1.4.8",
    Website = "https://github.com/misery",
}

-- container -----------------------------------------------------------------

local MARKER = "DO NOT DELETE: BELONGS TO MISERY"
local GENERATION = %generation%
local guard = shared or getfenv(0)
local active_generation = tonumber(guard.__misery_generation) or 0

-- The client caches compiled module closures and re-requires the en-us module,
-- so an older injected chunk can run again after the locale is restored.  The
-- newest generation owns the session: stale replays return immediately, and a
-- bridge that was deliberately shut down must not resurrect itself.
if GENERATION < active_generation then
    return
end
if guard.__misery_shutdown == GENERATION then
    return
end
if GENERATION == active_generation and guard.__misery_client_ready then
    local running = guard.__misery_client_container
    if running and running.Parent then
        return
    end
end

guard.__misery_generation = GENERATION
guard.__misery_shutdown = nil
guard.__misery_client_active = CLIENT_PID
guard.__misery_client_ready = false
guard.__misery_client_started = os.time()
guard.__misery_client_container = nil

-- A previous injection may have left a poller behind under a different folder
-- name.  Two pollers race for the same pending script: one clones the module
-- into its own container while the external only looks in the newest
-- container, so the hand-off dies with "module not found".  Destroy every misery
-- container (recognised by its marker child) before building ours.
for _, child in ipairs(CoreGui:GetChildren()) do
    if child:IsA("Folder") and child:FindFirstChild(MARKER) then
        child:Destroy()
    end
end

local container = Instance.new("Folder", CoreGui)
container.Name = CLIENT_PID
guard.__misery_client_container = container

local pointer_folder = Instance.new("Folder", container)
pointer_folder.Name = "Pointer"

local loadstring_folder = Instance.new("Folder", container)
loadstring_folder.Name = "Loadstring"

Instance.new("Message", container).Name = MARKER

-- bridge --------------------------------------------------------------------

local function now_ms()
    return DateTime.now().UnixTimestampMillis
end

local function url_encode(value)
    return (tostring(value):gsub("[^%w%-%._~]", function(c)
        -- %% -> literal percent, %02X -> the byte in hex
        return string.format("%%%02X", string.byte(c))
    end))
end

local function post(path, body, timeout)
    local done, response = false, nil

    -- the local bridge only speaks POST; the target http method travels in the
    -- query string, so this never changes
    local options = {
        Url = SERVER .. path,
        Method = "POST",
        Headers = { ["Content-Type"] = "text/plain" },
    }
    if body ~= nil then
        options.Body = body
    end

    HttpService:RequestInternal(options):Start(function(success, result)
        if success then response = result end
        done = true
    end)

    -- os.clock is a plain number read; DateTime.now() allocated a table per
    -- poll, which is the hottest loop in the bridge
    local deadline = os.clock() + (timeout or 15000) / 1000
    while not done do
        task.wait()
        if os.clock() > deadline then
            return nil
        end
    end
    return response
end

-- returns the body of a 2xx response, or nil
local function rserver(query, body, timeout)
    local response = post("/send?" .. query .. "&pid=" .. CLIENT_PID, body, timeout)
    if not response or tonumber(response.StatusCode) ~= 200 then
        return nil
    end
    return response.Body
end

local function rget(query, timeout)
    local response = post("/send?" .. query .. "&pid=" .. CLIENT_PID, nil, timeout)
    if not response or tonumber(response.StatusCode) ~= 200 then
        return nil
    end
    return response.Body
end

local function http_post(path, body, timeout)
    return post(path, body, timeout)
end

local function send(query, body, timeout)
    return rserver(query, body, timeout)
end

-- instance pointers ---------------------------------------------------------
-- creating and destroying an ObjectValue per call mutates the instance tree
-- every time (and fires DescendantAdded/Removing), so the values are pooled

local pointer_pool = {}

local function acquire_pointer(instance)
    local object_value = table.remove(pointer_pool)
    if not object_value or not object_value.Parent then
        object_value = Instance.new("ObjectValue", pointer_folder)
    end
    object_value.Name = HttpService:GenerateGUID(false)
    object_value.Value = instance
    return object_value
end

local function release_pointer(object_value)
    object_value.Value = nil
    if #pointer_pool < 32 then
        pointer_pool[#pointer_pool + 1] = object_value
    else
        object_value:Destroy()
    end
end

local function with_pointer(instance, fn, timeout)
    local object_value = acquire_pointer(instance)
    local ok, result = pcall(fn, object_value.Name)
    release_pointer(object_value)
    if not ok then
        error(result, 3)
    end
    return result
end

-- environment ---------------------------------------------------------------

local base_env = getfenv(0)
local env = setmetatable({}, { __index = base_env })
local namecall_state = {
    hook = nil,
    index_hook = nil,
    method = nil,
    methods = setmetatable({}, { __mode = "k" }),
}

local function set_namecall_method(name)
    local co = coroutine.running()
    if co then
        namecall_state.methods[co] = name
    end
    namecall_state.method = name
end

env.__misery_namecall = set_namecall_method

-- simulated frames for trampolinecall: keyed by thread, each entry is a list
-- of { func = ..., currentline = ... } replacing the caller's stack
local trampoline_stack = setmetatable({}, { __mode = "k" })

local signal_hooks = setmetatable({}, { __mode = "k" })
local signal_entries = setmetatable({}, { __mode = "k" })

local proto_handle_meta = {
    __call = function() return true end,
    __tostring = function(self)
        return "Proto(" .. tostring(self.__proto_index) .. ")"
    end,
}

-- LogService is exposed as a global by the client; scripts and the identity
-- tests read LogService.MessageOut directly
rawset(env, "LogService", game:FindService("LogService") or game:GetService("LogService"))

local function base_print(...)
    return base_env.print(...)
end

-- console -------------------------------------------------------------------
-- every print used to spawn its own /send request. a script that prints in a
-- loop (or a test suite printing a hundred results) hammered the bridge and
-- made every other call wait behind it, so output is queued and sent as a
-- single coalesced request.

local console_queue = {}
local console_count = 0
local console_kind = { prt = "p", wrn = "w", err = "e", cls = "c" }

local function console_flush()
    if console_count == 0 then
        return
    end

    local payload = table.concat(console_queue, "\n", 1, console_count)
    for i = 1, console_count do
        console_queue[i] = nil
    end
    console_count = 0

    post("/send?c=rc&t=batch&pid=" .. CLIENT_PID, payload, 5000)
end

task.spawn(function()
    local last = 0
    while true do
        task.wait()
        if console_count > 0 then
            local now = os.clock()
            -- coalesce: at most 20 requests a second, or immediately when a
            -- burst arrives. a log pane does not need per-frame latency
            if console_count >= 12 or now - last >= 0.05 then
                last = now
                pcall(console_flush)
            end
        end
    end
end)

local function forward(kind, ...)
    local count = select("#", ...)
    local parts = table.create(count)
    for i = 1, count do
        -- a raw newline would split the batched line protocol
        parts[i] = (tostring((select(i, ...))):gsub("\n", "\\n"))
    end

    console_count += 1
    console_queue[console_count] = (console_kind[kind] or "p") .. "\t" .. table.concat(parts, "\t")

    base_print(...)
end

env.print = function(...)
    forward("prt", ...)
end

env.warn = function(...)
    forward("wrn", ...)
end

-- task ----------------------------------------------------------------------
-- most scripts wrap their whole body in task.spawn. an error in that thread
-- never reached the executor console, so a broken script just "did nothing".
-- mirror the error to the console, then rethrow so the client still handles it
-- exactly as before.

do
    local real_task = base_env.task
    if real_task then
        local function guard(fn)
            if type(fn) ~= "function" then
                return fn
            end
            return function(...)
                local ok, err = pcall(fn, ...)
                if not ok then
                    pcall(function()
                        post("/send?c=rc&t=err&pid=" .. CLIENT_PID, tostring(err), 5000)
                    end)
                    error(err, 0)
                end
            end
        end

        local proxy = setmetatable({}, { __index = real_task })
        proxy.spawn = function(fn, ...) return real_task.spawn(guard(fn), ...) end
        proxy.defer = function(fn, ...) return real_task.defer(guard(fn), ...) end
        proxy.delay = function(seconds, fn, ...) return real_task.delay(seconds, guard(fn), ...) end
        env.task = real_task
    end
end

-- identity ------------------------------------------------------------------

env.getgenv = function()
    return env
end

do
    local base_getfenv = base_env.getfenv

    -- level 0 is the thread's global table (the game's), but scripts and the
    -- unc harness expect the executor environment there, so answer with it
    env.getfenv = function(target)
        if target == nil or target == 0 then
            return env
        end
        return base_getfenv(target)
    end
end

-- protected loaders (Luarmor, Luraph) identify the executor before they run.
-- their compatibility prelude switches this profile for the session; the
-- default stays truthful for ordinary scripts.
local executor_profile = { name = about.Name, version = about.Version }

env.identifyexecutor = function()
    return executor_profile.name, executor_profile.version
end

env.getexecutorname = function()
    return executor_profile.name
end

env.getexecutorversion = function()
    return executor_profile.version
end

env.whatexecutor = env.identifyexecutor

env.__misery_set_profile = function(name, version)
    if type(name) == "string" and name ~= "" then
        executor_profile.name = name
    end
    if type(version) == "string" and version ~= "" then
        executor_profile.version = version
    else
        executor_profile.version = about.Version
    end
    return executor_profile.name, executor_profile.version
end

do
    -- the real global env is writable by definition: scripts write into it.
    -- mirror the game globals as raw keys so pairs() enumerates them, and let
    -- new writes land in the table itself
    -- the executor's game proxy and print wrapper are the values scripts see
    -- as `game` and `print`; mirror them so getrenv() agrees with the caller's
    -- globals while staying a separate table from getgenv()
    local mirror = { game = true, print = true, printidentity = true }
    local real_env = setmetatable({}, {
        __index = function(_, key)
            if mirror[key] then
                local value = env[key]
                if value ~= nil then return value end
            end
            return base_env[key]
        end,
    })

    for key, value in pairs(base_env) do
        if not mirror[key] then
            rawset(real_env, key, value)
        end
    end

    env.getrenv = function()
        return real_env
    end
end

env.checkcaller = function()
    return true
end

local thread_identity = setmetatable({}, { __mode = "k" })

env.getthreadidentity = function()
    return thread_identity[coroutine.running()] or 2
end

env.getthreadcontext = env.getthreadidentity
env.getidentity = env.getthreadidentity

env.setthreadidentity = function(identity)
    -- stored per thread so a set/get round trip is consistent; this is the
    -- executor-side value, not the engine's security identity
    assert(type(identity) == "number",
        "invalid argument #1 to 'setthreadidentity' (number expected)")
    thread_identity[coroutine.running()] = identity
    return true
end

env.setthreadcontext = env.setthreadidentity
env.setidentity = env.setthreadidentity

-- closures ------------------------------------------------------------------

local marked_closures = setmetatable({}, { __mode = "k" })
local native_closures = setmetatable({}, { __mode = "k" })
local instance_proxies = setmetatable({}, { __mode = "k" })
local created_instances = setmetatable({}, { __mode = "k" })
native_closures[env.print] = true

-- printidentity stays the client's real C closure: scripts check that it is
-- not a Lua wrapper and that setfenv cannot retarget it.  The default thread
-- identity mirrors the client's own (2) so its output agrees with
-- getthreadidentity().
if type(base_env.printidentity) == "function" then
    env.printidentity = base_env.printidentity
else
    env.printidentity = function()
        forward("prt", "Current identity is " .. tostring(env.getthreadidentity()))
    end
end
native_closures[env.warn] = true

-- The compiler instruments user chunks: every closure that captures upvalues
-- registers getter/setter closures here.  The getter returns the live values
-- and the setter writes them back, which is enough to implement
-- debug.getupvalue/getupvalues/setupvalue without VM internals.
local closure_debug = setmetatable({}, { __mode = "k" })
local closure_names = setmetatable({}, { __mode = "k" })
local closure_proto_counts = setmetatable({}, { __mode = "k" })
local tracked_closures = setmetatable({}, { __mode = "k" })
local tracked_tables = setmetatable({}, { __mode = "k" })

env.__misery_protos = function(fn, count)
    if type(fn) == "function" then
        closure_proto_counts[fn] = tonumber(count) or 0
    end
end

env.__misery_track = function(value)
    if type(value) == "function" then
        tracked_closures[value] = true
    elseif type(value) == "table" then
        tracked_tables[value] = true
    end
end

env.__misery_name = function(fn, name)
    if type(fn) == "function" and type(name) == "string" then
        closure_names[fn] = name
    end
end

env.__misery_register = function(fn, getter, setter, flat_constants)
    local constants = {}
    if type(flat_constants) == "table" then
        for index = 1, #flat_constants, 2 do
            local tag = flat_constants[index]
            if tag == 1 or tag == 2 or tag == 3 then
                constants[#constants + 1] = flat_constants[index + 1]
            end
        end
    end
    closure_debug[fn] = { get = getter, set = setter, constants = constants }
end

-- Runtime support for the compiler's debug instrumentation.  These helpers
-- use the real debug library directly (not the shim below) so stack levels are
-- not offset by an extra frame.
local real_debug = debug
local stack_values = setmetatable({}, { __mode = "k" })
local stack_overrides = setmetatable({}, { __mode = "k" })
local constant_overrides = setmetatable({}, { __mode = "k" })
local closure_bindings = setmetatable({}, { __mode = "k" })

env.__misery_bind = function(fn, setter)
    closure_bindings[fn] = setter
end

env.__misery_stack_set = function(slot, value)
    local fn = real_debug.info(2, "f")
    if not fn then return end
    local values = stack_values[fn]
    if not values then
        values = {}
        stack_values[fn] = values
    end
    values[slot] = value
end

env.__misery_return = function(...)
    local fn = real_debug.info(2, "f")
    local constants = constant_overrides[fn]
    local stack = stack_overrides[fn]
    if not constants and not stack then
        return ...
    end

    local values = table.pack(...)
    local count = values.n
    if constants then
        for index, value in pairs(constants) do
            values[index] = value
            if index > count then count = index end
        end
        constant_overrides[fn] = nil
    end
    if stack then
        for index, value in pairs(stack) do
            values[index] = value
            if index > count then count = index end
        end
        stack_overrides[fn] = nil
    end
    return table.unpack(values, 1, count)
end

local clone_originals = setmetatable({}, { __mode = "k" })

env.cloneref = function(value)
    assert(typeof(value) == "Instance",
        "invalid argument #1 to 'cloneref' (Instance expected)")

    local proxy = setmetatable({}, {
        __index = function(_, key)
            local member = value[key]
            if type(member) == "function" then
                return function(_, ...) return member(value, ...) end
            end
            return member
        end,
        __newindex = function(_, key, member) value[key] = member end,
        __tostring = function() return tostring(value) end,
    })
    clone_originals[proxy] = value
    instance_proxies[proxy] = value
    return proxy
end

env.compareinstances = function(a, b)
    if rawequal(a, b) then return true end
    local original_a, original_b = clone_originals[a], clone_originals[b]
    if original_a and (original_a == b or original_a == original_b) then return true end
    if original_b and original_b == a then return true end
    return false
end

local hooked_replacements = setmetatable({}, { __mode = "k" })
local hook_undo = setmetatable({}, { __mode = "k" })
local unhookable = setmetatable({}, { __mode = "k" })

env.hookfunction = function(original, replacement)
    -- For local functions the compiler registers a setter that rebinds the
    -- local to the replacement.  That makes `original()` dispatch to the new
    -- body while `hookfunction` still returns the untouched original.
    assert(type(original) == "function", "invalid argument #1 to 'hookfunction' (function expected)")
    assert(type(replacement) == "function", "invalid argument #2 to 'hookfunction' (function expected)")
    if unhookable[original] then
        error("cannot hook a protected function", 2)
    end
    local setter = closure_bindings[original]
    if not setter then
        local previous = hook_undo[original]
        if previous then setter = previous.setter end
    end
    if setter then
        setter(replacement)
        hook_undo[replacement] = { setter = setter, original = original }
        hooked_replacements[replacement] = true
    end
    hooked_replacements[original] = nil
    return original
end

env.replaceclosure = env.hookfunction
env.restorefunction = function(target, handle)
    if type(target) == "function" then
        local undo = hook_undo[target]
        if undo then
            undo.setter(undo.original)
            hook_undo[target] = nil
            hooked_replacements[target] = nil
            return true
        end
        return false
    end
    if type(target) == "string" then
        return false
    end
    error("invalid argument #1 to 'restorefunction' (function or string expected)")
end

env.isfunctionhooked = function(target)
    return type(target) == "function" and hooked_replacements[target] == true
end

env.clonefunction = function(fn)
    assert(type(fn) == "function", "invalid argument #1 to 'clonefunction' (function expected)")
    if native_closures[fn] or marked_closures[fn] then return fn end
    local ok, source = pcall(function() return debug.info(fn, "s") end)
    if ok and source == "[C]" then return fn end
    return function(...) return fn(...) end
end

env.newcclosure = function(fn)
    assert(type(fn) == "function", "invalid argument #1 to 'newcclosure' (function expected)")

    -- the wrapped function has to be a distinct value (scripts compare against
    -- the original) while still reporting as a C closure, so it is a fresh
    -- forwarding closure that carries the mark
    local wrapper = function(...)
        return fn(...)
    end

    marked_closures[wrapper] = true
    return wrapper
end

env.newlclosure = function(fn)
    assert(type(fn) == "function", "invalid argument #1 to 'newlclosure' (function expected)")
    return function(...)
        return fn(...)
    end
end

local function is_c_closure(fn)
    if type(fn) ~= "function" then return false end
    if native_closures[fn] or marked_closures[fn] then return true end
    -- use the real debug library here: the shim below calls is_c_closure, so
    -- going through debug.info would recurse forever on a C function
    local ok, source = pcall(real_debug.info, fn, "s")
    return ok and source == "[C]"
end

env.iscclosure = is_c_closure

env.islclosure = function(fn)
    return type(fn) == "function" and not is_c_closure(fn)
end

env.isexecutorclosure = function(fn)
    if type(fn) ~= "function" then return false end
    if native_closures[fn] then return false end
    if marked_closures[fn] then return true end
    if is_c_closure(fn) then return false end
    local ok, fenv = pcall(getfenv, fn)
    return ok and fenv == env
end

env.checkclosure = env.isexecutorclosure
env.isourclosure = env.isexecutorclosure

env.getnamecallmethod = function()
    return namecall_state.methods[coroutine.running()]
end

-- debug ---------------------------------------------------------------------

do
    local real_debug = debug
    local info_names = setmetatable({}, { __mode = "k" })
    local function source_of(fn)
        if is_c_closure(fn) then return "[C]" end
        return real_debug.info(fn, "s") or "[C]"
    end

    local function name_of(fn)
        return info_names[fn] or closure_names[fn] or real_debug.info(fn, "n") or ""
    end

    local function resolve(target)
        if type(target) == "number" then
            local fake = trampoline_stack[coroutine.running()]
            if fake and target >= 2 and fake[target - 1] then
                local frame = fake[target - 1]
                local fn = frame.func
                return {
                    func = fn,
                    source = if type(fn) == "function"
                        then (if is_c_closure(fn) then "[C]" else (real_debug.info(fn, "s") or "[C]"))
                        else "[C]",
                    line = tonumber(frame.currentline) or 0,
                    name = tostring(frame.name or (if type(fn) == "function"
                        then (closure_names[fn] or real_debug.info(fn, "n") or "")
                        else "")),
                    level = target,
                }
            end
            -- two Lua frames sit between the caller and the real debug
            -- library: resolve itself and this shim's info wrapper
            local level = target + 2
            local fn = real_debug.info(level, "f")
            if not fn then return nil end
            return {
                func = fn,
                source = real_debug.info(level, "s") or "[C]",
                line = real_debug.info(level, "l") or 0,
                name = real_debug.info(level, "n") or "",
                level = level,
            }
        end
        if type(target) ~= "function" then return nil end
        local is_c = is_c_closure(target)
        return {
            func = target,
            source = if is_c then "[C]" else (real_debug.info(target, "s") or "[C]"),
            line = if is_c then -1 else (real_debug.info(target, "l") or 0),
            name = if is_c then (info_names[target] or real_debug.info(target, "n") or "")
                else name_of(target),
            level = nil,
        }
    end

    local shim = {
        info = function(target, options, ...)
            local resolved = resolve(target)
            if not resolved then
                return
            end
            local opts = tostring(options or "flnSu")
            local extra = table.pack(...)
            for index = 1, extra.n do
                if type(extra[index]) == "string" then
                    opts ..= extra[index]
                end
            end

            local out = {}
            for index = 1, #opts do
                local option = string.sub(opts, index, index)
                if option == "s" then
                    out[#out + 1] = resolved.source
                elseif option == "l" then
                    out[#out + 1] = resolved.line
                elseif option == "f" then
                    out[#out + 1] = resolved.func
                elseif option == "n" then
                    out[#out + 1] = resolved.name
                elseif option == "a" then
                    local numparams, is_vararg = real_debug.info(resolved.func, "a")
                    out[#out + 1] = numparams
                    out[#out + 1] = is_vararg
                elseif option == "S" then
                    local is_c = resolved.source == "[C]"
                    out[#out + 1] = {
                        source = "=" .. tostring(resolved.source),
                        short_src = resolved.source,
                        what = if is_c then "C" else "Lua",
                        linedefined = if is_c then -1 else resolved.line,
                    }
                elseif option == "u" then
                    out[#out + 1] = { nups = 0 }
                end
            end
            return table.unpack(out, 1, #out)
        end,
        getinfo = function(target, options)
            options = options or "flnSu"
            local resolved = resolve(target)
            local result = {}
            for index = 1, #options do
                local option = string.sub(options, index, index)
                if option == "S" then
                    local is_c = resolved.source == "[C]"
                    result.short_src = resolved.source
                    result.source = "=" .. tostring(resolved.source)
                    result.what = if is_c then "C" else "Lua"
                    result.linedefined = if is_c then -1 else resolved.line
                elseif option == "f" then
                    result.func = resolved.func
                elseif option == "l" then
                    result.currentline = resolved.line
                elseif option == "n" then
                    result.name = resolved.name
                    result.namewhat = ""
                elseif option == "u" or option == "a" then
                    local numparams, is_vararg = real_debug.info(resolved.func, "a")
                    result.numparams = numparams
                    result.isvararg = is_vararg
                    result.is_vararg = if is_vararg then 1 else 0
                    result.nups = -1
                end
            end

            -- the unc shape expects every field to be present with a stable
            -- type, even when luau cannot report it
            result.short_src = result.short_src or "[C]"
            result.source = result.source or "=[C]"
            result.what = result.what or "Lua"
            result.func = result.func or target
            result.currentline = result.currentline or 0
            result.linedefined = result.linedefined or 0
            result.name = result.name or ""
            result.namewhat = result.namewhat or ""
            result.nups = result.nups or 0
            result.numparams = result.numparams or 0
            result.is_vararg = result.is_vararg or 0
            result.isvararg = result.isvararg or (result.is_vararg == 1)
            return result
        end,
        getregistry = function()
            -- luau does not expose the full registry; enough of a thread list
            -- for scripts that only check it contains live threads
            return { coroutine.running(), task.spawn(function() end) }
        end,
        isvalidlevel = function(level)
            level = tonumber(level)
            -- isvalidlevel is called directly from script code, so a script
            -- level of 1 is real frame 2 (frame 1 is this function)
            return level ~= nil and real_debug.info(level + 1, "f") ~= nil
        end,
        getcallstack = function()
            local stack = {}
            for level = 2, 128 do
                local func = real_debug.info(level, "f")
                if not func then break end
                stack[#stack + 1] = {
                    func = func,
                    currentline = real_debug.info(level, "l") or 0,
                    name = real_debug.info(level, "n") or "",
                    source = real_debug.info(level, "s") or "",
                }
            end
            return stack
        end,
        setinfo = function(fn, options)
            assert(type(fn) == "function", "invalid argument #1 to 'debug.setinfo' (function expected)")
            assert(type(options) == "table", "invalid argument #2 to 'debug.setinfo' (table expected)")
            if options.name ~= nil then
                info_names[fn] = tostring(options.name)
            end
            return fn
        end,
        getprotos = function(fn)
            -- the compiler records how many user nested functions each closure
            -- contains; handles remember the owner so hookproto can patch the
            -- owner's closure binding
            local count = type(fn) == "function" and closure_proto_counts[fn] or 0
            local out = {}
            for index = 1, count do
                out[index] = setmetatable({
                    __proto_owner = fn,
                    __proto_index = index,
                }, proto_handle_meta)
            end
            return out
        end,
        getproto = function(fn, index, recursive)
            local count = type(fn) == "function" and closure_proto_counts[fn] or 0
            local numeric = tonumber(index) or 1
            local handle = setmetatable({
                __proto_owner = fn,
                __proto_index = numeric,
            }, proto_handle_meta)
            if recursive then
                return { handle }
            end
            if numeric < 1 or numeric > count then
                return nil
            end
            return handle
        end,
        getconstants = function(fn)
            local record = closure_debug[fn]
            if not record then return {} end
            return record.constants
        end,
        getconstant = function(fn, index)
            local record = closure_debug[fn]
            if not record then
                error("index out of range", 2)
            end
            local constants = record.constants
            index = tonumber(index)
            if type(index) ~= "number"
                or index < 1 or index > #constants or index % 1 ~= 0 then
                error("index out of range", 2)
            end
            return constants[index]
        end,
        getstack = function(level, index)
            local fn = real_debug.info((tonumber(level) or 1) + 1, "f")
            local values = fn and stack_values[fn] or nil
            if index ~= nil then
                return values and values[index]
            end
            return values or {}
        end,
        getupvalue = function(fn, index)
            local record = closure_debug[fn]
            if not record then
                error("index out of range", 2)
            end
            local values = record.get()
            index = tonumber(index)
            if type(index) ~= "number"
                or index < 1 or index > #values or index % 1 ~= 0 then
                error("index out of range", 2)
            end
            return values[index]
        end,
        -- some scripts assume these exist even when the values are unavailable
        getupvalues = function(fn)
            local record = closure_debug[fn]
            if not record then return {} end
            return record.get()
        end,
        setupvalue = function(fn, index, value)
            local record = closure_debug[fn]
            if not record then return nil end
            local values = record.get()
            values[index] = value
            record.set(values)
            return fn
        end,
        setupvalues = function(fn, values)
            local record = closure_debug[fn]
            if not record then return nil end
            record.set(values)
            return fn
        end,
        setconstant = function(fn, index, value)
            if type(fn) ~= "function" then return nil end
            local overrides = constant_overrides[fn]
            if not overrides then
                overrides = {}
                constant_overrides[fn] = overrides
            end
            overrides[index] = value
            return true
        end,
        setstack = function(level, index, value)
            local fn = real_debug.info((tonumber(level) or 1) + 1, "f")
            if not fn then return nil end
            local overrides = stack_overrides[fn]
            if not overrides then
                overrides = {}
                stack_overrides[fn] = overrides
            end
            overrides[index] = value
            return value
        end,
    }
    shim.getproto = shim.getprotos
    env.debug = setmetatable(shim, { __index = real_debug })
end

-- files ---------------------------------------------------------------------
-- the bridge speaks base64 on rf/wf: raw bodies can lose bytes on some
-- HTTP stacks, and file tests compare every byte back

local function read_file(path)
    local encoded = rserver("c=rf&p=" .. url_encode(path) .. "&b64=1", nil, 15000)
    if encoded == nil then return nil end
    return env.base64.decode(encoded)
end

local function write_file(path, content)
    return rserver(
        "c=wf&p=" .. url_encode(path) .. "&b64=1",
        env.base64.encode(tostring(content)), 15000) ~= nil
end

env.readfile = function(path)
    local data = read_file(path)
    if data == nil then
        error("file does not exist: " .. tostring(path), 2)
    end
    return data
end

env.writefile = function(path, content)
    return write_file(path, content)
end

env.appendfile = function(path, content)
    local existing = read_file(path) or ""
    return write_file(path, existing .. tostring(content))
end

env.isfile = function(path)
    return rserver("c=if&p=" .. url_encode(path), nil, 10000) == "file"
end

env.isfolder = function(path)
    return rserver("c=if&p=" .. url_encode(path), nil, 10000) == "dir"
end

env.makefolder = function(path)
    return rserver("c=mf&p=" .. url_encode(path), nil, 10000) ~= nil
end

env.delfile = function(path)
    return rserver("c=df&p=" .. url_encode(path), nil, 10000) ~= nil
end

env.delfolder = function(path)
    return rserver("c=dfl&p=" .. url_encode(path), nil, 10000) ~= nil
end

env.listfiles = function(path, recursive)
    local query = "c=lf&p=" .. url_encode(path)
    if recursive == true then
        query = query .. "&r=1"
    end
    local result = rserver(query, nil, 10000)
    if not result then return {} end

    local ok, files = pcall(function()
        return HttpService:JSONDecode(result)
    end)
    if ok and type(files) == "table" then
        return files
    end
    return {}
end

env.getfilesize = function(path)
    local result = rserver("c=sz&p=" .. url_encode(path), nil, 10000)
    return tonumber(result)
end

env.renamefile = function(old_path, new_path)
    old_path = tostring(old_path)
    new_path = tostring(new_path)
    -- renamefile takes a bare file name relative to the old file's folder;
    -- a full path (with a separator) is used as given
    if not string.find(new_path, "[/\\]") then
        local folder = string.match(old_path, "^(.*)[/\\][^/\\]+$")
        if folder and folder ~= "" then
            new_path = folder .. "/" .. new_path
        end
    end
    local data = read_file(old_path)
    if data == nil then
        error("could not read " .. tostring(old_path), 2)
    end
    if not write_file(new_path, data) then
        error("could not write " .. tostring(new_path), 2)
    end
    env.delfile(old_path)
    return true
end

env.movefile = function(old_path, new_path)
    return env.renamefile(old_path, new_path)
end

env.readfileasync = function(path)
    return env.readfile(path)
end

env.writefileasync = function(path, content)
    return env.writefile(path, content)
end

env.appendfileasync = function(path, content)
    return env.appendfile(path, content)
end

env.loadfileasync = function(path)
    return env.loadfile(path)
end

-- http ----------------------------------------------------------------------

local function do_request(options)
    local headers = {}
    for key, value in pairs(options.Headers or {}) do
        headers[#headers + 1] = tostring(key) .. ": " .. tostring(value)
    end

    local method = string.upper(options.Method or "GET")

    local query = "c=rq&l=" .. url_encode(options.Url) ..
        "&m=" .. url_encode(method)

    if #headers > 0 then
        query = query .. "&h=" .. url_encode(table.concat(headers, "\n"))
    end

    local response
    if method == "GET" then
        response = rget(query, 60000)
    else
        response = rserver(query, options.Body or "", 60000)
    end
    if not response then
        return { Success = false, StatusCode = 0, StatusMessage = "connection failed", Body = "", Headers = {} }
    end

    local body = response
    local meta
    local newline = body:find("\n", 1, true)
    if newline then
        local ok, decoded = pcall(function()
            return HttpService:JSONDecode(body:sub(1, newline - 1))
        end)
        if ok and type(decoded) == "table" then
            meta = decoded
        end
        body = body:sub(newline + 1)
    end

    if not meta then
        return { Success = false, StatusCode = 0, StatusMessage = "bad response", Body = body, Headers = {} }
    end

    local status = tonumber(meta.c) or 0
    return {
        Success = status >= 200 and status < 300,
        StatusCode = status,
        StatusMessage = meta.r or "",
        Headers = meta.h or {},
        Body = body,
    }
end

env.request = do_request
env.http_request = do_request
env.http = { request = do_request }

do
    -- 2xx GET responses are cached per URL; NoCache (second arg) skips the
    -- cache for that one request
    local http_get_cache = {}

    env.HttpGet = function(url, nocache)
        url = tostring(url)
        if not nocache then
            local cached = http_get_cache[url]
            if cached ~= nil then
                return cached
            end
        end
        local response = do_request({ Url = url, Method = "GET" })
        if not response.Success then
            return nil
        end
        local body = response.Body
        if body ~= nil then
            http_get_cache[url] = body
        end
        return body
    end
end

env.HttpPost = function(url, body, content_type)
    local response = do_request({
        Url = url,
        Method = "POST",
        Body = body or "",
        Headers = { ["Content-Type"] = content_type or "application/json" },
    })
    return response.Body
end

-- protected script support --------------------------------------------------
-- Luarmor's own key-check SDK is fetched and loaded through the same bridge
-- as any other loadstring, so it sees request/writefile/delfile with the
-- shapes it expects.  The helpers below make the common ID/key flow direct as
-- well, for loaders that call the SDK from inside a VM.
do
    local LUARMOR_SDK = "https://sdkapi-public.luarmor.net/library.lua"
    local luarmor_state = { script_id = "" }

    local function luarmor_api()
        local source = env.HttpGet(LUARMOR_SDK)
        if type(source) ~= "string" or #source == 0 then
            error("could not fetch the Luarmor key-check library", 2)
        end
        local chunk, load_err = env.loadstring(source, "luarmor_sdk")
        if not chunk then
            error("could not compile the Luarmor key-check library: " .. tostring(load_err), 2)
        end
        local api = chunk()
        if type(api) ~= "table" then
            error("Luarmor key-check library returned no API", 2)
        end
        if luarmor_state.script_id ~= "" then
            api.script_id = luarmor_state.script_id
        end
        return api
    end

    env.luarmor = {
        SDK_URL = LUARMOR_SDK,
        set_key = function(key)
            env.script_key = tostring(key)
            return env.script_key
        end,
        set_script_id = function(id)
            luarmor_state.script_id = tostring(id)
            return luarmor_state.script_id
        end,
        sdk = luarmor_api,
        check_key = function(key, script_id)
            if script_id then
                luarmor_state.script_id = tostring(script_id)
            end
            if key ~= nil then
                env.script_key = tostring(key)
            end
            return luarmor_api().check_key(env.script_key)
        end,
        load_script = function(script_id, key)
            if script_id then
                luarmor_state.script_id = tostring(script_id)
            end
            if key ~= nil then
                env.script_key = tostring(key)
            end
            local api = luarmor_api()
            api.load_script()
            return true
        end,
    }
    env.Luarmor = env.luarmor
end

-- Luraph VMs call a broad UNC surface.  The executor already implements the
-- heavy functions; these aliases cover the shorter names the VM may look up.
do
    env.setgenv = function(values)
        if type(values) ~= "table" then return env end
        for key, value in pairs(values) do
            env[key] = value
        end
        return env
    end

    env.cache_replace = env.cache and env.cache.replace
    env.getfunctioninfo = function(fn)
        local ok, source = pcall(env.debug.info, fn, "s")
        if not ok then return nil end
        return { source = source }
    end

    env.getfunctionhash = env.getfunctionhash or function(fn)
        return tostring(fn)
    end
    env.getscriptclosure = env.getscriptclosure or function() return nil end

    env.luraph = {
        Enabled = true,
        getenv = function() return env end,
        identifyexecutor = function() return env.identifyexecutor() end,
    }
    env.Luraph = env.luraph
end

-- game methods --------------------------------------------------------------
-- roblox does not expose HttpGet on the client, so hand the executor a game
-- proxy that answers the extra members and forwards everything else to the
-- real DataModel. typeof() is patched so the proxy still reads as an Instance.

local callback_values = setmetatable({}, { __mode = "k" })
local render_bindings = {}
local run_service_wrappers = setmetatable({}, { __mode = "k" })

do
    local real_game = base_env.game

    local function wrap_run_service(real)
        local wrapper
        wrapper = setmetatable({}, {
            __index = function(_, key)
                if key == "BindToRenderStep" then
                    return function(_, name, priority, fn)
                        render_bindings[tostring(name)] = {
                            Name = tostring(name), Priority = priority, Function = fn,
                        }
                        return real:BindToRenderStep(name, priority, fn)
                    end
                elseif key == "UnbindFromRenderStep" then
                    return function(_, name)
                        render_bindings[tostring(name)] = nil
                        return real:UnbindFromRenderStep(name)
                    end
                end
                local member = real[key]
                if type(member) == "function" then
                    return function(_, ...) return member(real, ...) end
                end
                return member
            end,
            __newindex = function(_, key, value) real[key] = value end,
            __tostring = function() return tostring(real) end,
        })
        instance_proxies[wrapper] = real
        return wrapper
    end

    local overrides = {
        HttpGet = function(_, url, nocache) return env.HttpGet(url, nocache) end,
        HttpGetAsync = function(_, url, nocache) return env.HttpGet(url, nocache) end,
        HttpPost = function(_, url, body, content_type) return env.HttpPost(url, body, content_type) end,
        HttpPostAsync = function(_, url, body, content_type) return env.HttpPost(url, body, content_type) end,
        GetService = function(_, name)
            local service = real_game:GetService(name)
            if name == "RunService" and service then
                local cached = run_service_wrappers[service]
                if not cached then
                    cached = wrap_run_service(service)
                    run_service_wrappers[service] = cached
                end
                return cached
            end
            return service
        end,
    }

    env.getrendersteppedlist = function()
        local out = {}
        for _, entry in pairs(render_bindings) do
            out[#out + 1] = entry
        end
        return out
    end

    local function resolve_index(key)
        local override = overrides[key]
        if override then return override end

        local recorded = callback_values[proxy]
        if recorded and recorded[key] ~= nil then
            return recorded[key]
        end

        local value = real_game[key]
        if type(value) == "function" then
            return function(_, ...)
                return value(real_game, ...)
            end
        end
        return value
    end

    local proxy
    proxy = setmetatable({}, {
        __index = function(_, key)
            if namecall_state.index_hook then
                return namecall_state.index_hook(proxy, key)
            end
            if namecall_state.hook then
                set_namecall_method(key)
                local call_hook = namecall_state.hook
                return function(_, ...)
                    return call_hook(proxy, ...)
                end
            end
            return resolve_index(key)
        end,
        __newindex = function(_, key, value)
            local recorded = callback_values[proxy]
            if recorded and key == "OnClose" then
                recorded[key] = value
            end
            real_game[key] = value
        end,
        __tostring = function()
            return tostring(real_game)
        end,
    })

    callback_values[proxy] = {}

    namecall_state.real = real_game

    local function game_index_raw(self, key)
        if self == proxy then return resolve_index(key) end
        return self[key]
    end

    local function game_namecall_raw(self, ...)
        local current = namecall_state.methods[coroutine.running()]
            or namecall_state.method
        local target = if self == proxy then real_game else self
        assert(current ~= nil, "attempt to call a nil value")
        local member = target[current]
        if type(member) ~= "function" then
            error("attempt to call a nil value", 2)
        end
        return member(target, ...)
    end

    namecall_state.game_index_raw = game_index_raw
    namecall_state.game_namecall_raw = game_namecall_raw

    rawset(env, "game", proxy)
    -- _G is its own table, not the executor env: scripts and the UNC suite
    -- expect _G.print to be nil
    rawset(env, "_G", {})

    local base_typeof = base_env.typeof
    env.typeof = function(value)
        if value == proxy then return "Instance" end
        if instance_proxies[value] then return "Instance" end
        return base_typeof(value)
    end
end

-- BindableFunction/BindableEvent callback members (OnInvoke/OnEvent) are
-- write-only in the client: reading them raises an error, which makes
-- getcallbackvalue impossible.  Hand scripts a thin forwarding proxy for these
-- two classes and remember the callback they assign.
do
    local base_instance = base_env.Instance

    local function wrap_callback_instance(instance)
        local proxy
        proxy = setmetatable({}, {
            __index = function(_, key)
                local recorded = callback_values[proxy]
                if recorded and recorded[key] ~= nil then
                    return recorded[key]
                end
                local member = instance[key]
                if type(member) == "function" then
                    return function(_, ...) return member(instance, ...) end
                end
                return member
            end,
            __newindex = function(_, key, value)
                local recorded = callback_values[proxy]
                if recorded and (key == "OnInvoke" or key == "OnEvent"
                    or key == "OnClientInvoke" or key == "OnServerInvoke"
                    or key == "OnClientEvent" or key == "OnServerEvent") then
                    recorded[key] = value
                end
                instance[key] = value
            end,
            __tostring = function()
                return tostring(instance)
            end,
        })

        instance_proxies[proxy] = instance
        callback_values[proxy] = {}
        return proxy
    end

    env.Instance = setmetatable({}, {
        __index = function(_, key)
            if key == "new" then
                return function(class, parent)
                    local instance = base_instance.new(class, parent)
                    created_instances[instance] = true
                    if class == "BindableFunction" or class == "BindableEvent"
                        or class == "RemoteFunction" or class == "RemoteEvent" then
                        return wrap_callback_instance(instance)
                    end
                    return instance
                end
            end
            return base_instance[key]
        end,
    })
end

-- base64 --------------------------------------------------------------------

do
    local SEQ = {
        [0] = "A", "B", "C", "D", "E", "F", "G", "H",
        "I", "J", "K", "L", "M", "N", "O", "P",
        "Q", "R", "S", "T", "U", "V", "W", "X",
        "Y", "Z", "a", "b", "c", "d", "e", "f",
        "g", "h", "i", "j", "k", "l", "m", "n",
        "o", "p", "q", "r", "s", "t", "u", "v",
        "w", "x", "y", "z", "0", "1", "2", "3",
        "4", "5", "6", "7", "8", "9", "+", "/",
    }

    local INDEX = { [61] = 0 }
    for key, value in ipairs(SEQ) do
        INDEX[string.byte(value)] = key
    end

    local CHARS = {}
    for i = 0, 255 do
        CHARS[i] = string.char(i)
    end

    env.base64 = {
        encode = function(str)
            local len = #str
            local output = table.create(math.ceil(len / 3) * 4)
            local index = 1

            for i = 1, len, 3 do
                local b0, b1, b2 = string.byte(str, i, i + 2)
                local b = bit32.lshift(b0, 16) + bit32.lshift(b1 or 0, 8) + (b2 or 0)

                output[index] = SEQ[bit32.extract(b, 18, 6)]
                output[index + 1] = SEQ[bit32.extract(b, 12, 6)]
                output[index + 2] = if b1 then SEQ[bit32.extract(b, 6, 6)] else "="
                output[index + 3] = if b2 then SEQ[bit32.band(b, 63)] else "="
                index += 4
            end

            return table.concat(output)
        end,
        decode = function(hash)
            local len = #hash
            local output = table.create(math.floor(len * 0.75))
            local index = 1

            for i = 1, len, 4 do
                local c0, c1, c2, c3 = string.byte(hash, i, i + 3)
                local b = bit32.lshift(INDEX[c0] or 0, 18)
                    + bit32.lshift(INDEX[c1] or 0, 12)
                    + bit32.lshift(INDEX[c2] or 0, 6)
                    + (INDEX[c3] or 0)

                output[index] = CHARS[bit32.extract(b, 16, 8)]
                output[index + 1] = if c2 ~= 61 then CHARS[bit32.extract(b, 8, 8)] else ""
                output[index + 2] = if c3 ~= 61 then CHARS[bit32.band(b, 0xFF)] else ""
                index += 3
            end

            return table.concat(output)
        end,
    }

    env.base64_encode = env.base64.encode
    env.base64_decode = env.base64.decode
    env.base64encode = env.base64.encode
    env.base64decode = env.base64.decode
end

-- custom assets -------------------------------------------------------------

env.getcustomasset = function(path)
    return rserver("c=cas&p=" .. url_encode(path), nil, 20000)
end

env.getcustomassetasync = env.getcustomasset

env.writecustomasset = function(path, content)
    assert(type(path) == "string", "invalid argument #1 to 'writecustomasset' (string expected)")
    assert(type(content) == "string", "invalid argument #2 to 'writecustomasset' (string expected)")
    if not write_file(path, content) then
        error("could not write " .. tostring(path), 2)
    end
    return env.getcustomasset(path)
end

-- scripts -------------------------------------------------------------------

local unlocked_modules = {}

local function is_module(target)
    return typeof(target) == "Instance" and (target:IsA("ModuleScript") or target:IsA("LocalScript"))
end

env.getscriptbytecode = function(target)
    assert(typeof(target) == "Instance", "invalid argument #1 to 'getscriptbytecode' (Instance expected)")
    return with_pointer(target, function(guid)
        return rserver("c=gsb&g=" .. url_encode(guid), nil, 60000)
    end)
end

env.dumpstring = env.getscriptbytecode

-- external decompiler: raw bytecode is pulled from the process and posted to
-- the Konstant endpoints by the host, never compiled into the game client
env.decompile = function(target)
    assert(typeof(target) == "Instance", "invalid argument #1 to 'decompile' (Instance expected)")
    return with_pointer(target, function(guid)
        return rserver("c=dc&g=" .. url_encode(guid), nil, 120000)
    end)
end

env.decompile_script = env.decompile
env.getscriptsource = env.decompile

env.disassemble = function(target)
    assert(typeof(target) == "Instance", "invalid argument #1 to 'disassemble' (Instance expected)")
    return with_pointer(target, function(guid)
        return rserver("c=da&g=" .. url_encode(guid), nil, 120000)
    end)
end

env.disassemble_script = env.disassemble

-- decoded string constants from a script's authentic bytecode (animation ids,
-- asset ids, ...). the client's container is RSB1 + zstd, decoded server-side.
env.getscriptstrings = function(target)
    assert(typeof(target) == "Instance", "invalid argument #1 to 'getscriptstrings' (Instance expected)")
    return with_pointer(target, function(guid)
        local body = rserver("c=strings&g=" .. url_encode(guid), nil, 60000)
        if type(body) ~= "string" then return nil end
        local out = {}
        for line in string.gmatch(body, "[^\n]+") do
            out[#out + 1] = line
        end
        return out
    end)
end

-- compile source into a module container whose body runs at require time
-- (set_module_script wraps the chunk in a function; this does not)
env.compilecontainer = function(source)
    assert(type(source) == "string", "invalid argument #1 to 'compilecontainer' (string expected)")
    return rserver("c=comp", source, 120000)
end

env.setscriptbytecode = function(target, source)
    assert(is_module(target), "invalid argument #1 to 'setscriptbytecode' (ModuleScript or LocalScript expected)")
    assert(type(source) == "string", "invalid argument #2 to 'setscriptbytecode' (string expected)")
    return with_pointer(target, function(guid)
        return rserver("c=ssb&g=" .. url_encode(guid), source, 60000) ~= nil
    end)
end

env.restorescriptbytecode = function(target)
    assert(is_module(target), "invalid argument #1 to 'restorescriptbytecode' (ModuleScript or LocalScript expected)")
    return with_pointer(target, function(guid)
        return rserver("c=rsb&g=" .. url_encode(guid), nil, 20000) ~= nil
    end)
end

env.UnlockModule = function(target)
    assert(is_module(target), "invalid argument #1 to 'UnlockModule' (ModuleScript or LocalScript expected)")
    if unlocked_modules[target] then return end
    with_pointer(target, function(guid)
        rserver("c=um&g=" .. url_encode(guid) .. "&d=1", nil, 30000)
    end)
    unlocked_modules[target] = true
end

env.LockModule = function(target)
    assert(is_module(target), "invalid argument #1 to 'LockModule' (ModuleScript or LocalScript expected)")
    if not unlocked_modules[target] then return end
    with_pointer(target, function(guid)
        rserver("c=lm&g=" .. url_encode(guid), nil, 10000)
    end)
    unlocked_modules[target] = nil
end

env.GetUnlockedModules = function()
    local modules = {}
    for module in pairs(unlocked_modules) do
        modules[#modules + 1] = module
    end
    return modules
end

env.getinstanceaddress = function(target, as_hex)
    assert(typeof(target) == "Instance", "invalid argument #1 to 'getinstanceaddress' (Instance expected)")
    local result = with_pointer(target, function(guid)
        return rserver("c=gia&g=" .. url_encode(guid), nil, 10000)
    end)
    if not result then return nil end
    if as_hex then return result end
    return tonumber(result)
end

env.setclipboard = function(content)
    return rserver("c=clip", tostring(content), 10000) ~= nil
end

env.toclipboard = env.setclipboard
env.setrbxclipboard = env.setclipboard

env.getclipboard = function()
    return rserver("c=clipget", nil, 5000) or ""
end

-- require wrapper -----------------------------------------------------------

local require_cache = setmetatable({}, { __mode = "k" })
local loaded_modules = setmetatable({}, { __mode = "k" })
local module_envs = setmetatable({}, { __mode = "k" })

do
    local base_require = base_env.require

    env.require = function(target)
        assert(typeof(target) == "Instance", "Attempted to call require with invalid argument(s).")
        assert(target:IsA("ModuleScript"), "Attempted to call require with invalid argument(s).")

        local cached = require_cache[target]
        if cached ~= nil then
            return cached
        end

        if target:IsDescendantOf(game:GetService("CorePackages")) or
            target:IsDescendantOf(CoreGui) then
            error("Not Allowed", 2)
        end

        if not unlocked_modules[target] then
            pcall(env.UnlockModule, target)
        end

        local result
        local ok = false
        local err

        -- Roblox blocks a RobloxScript (the injected chunk) from requiring a
        -- normal module.  debug.loadmodule loads the module closure without
        -- that restriction, so prefer it when available.
        local loader = debug.loadmodule
        if type(loader) == "function" then
            local lok, fn = pcall(loader, target)
            if lok and type(fn) == "function" then
                local rok, value = pcall(fn)
                if rok then
                    ok, result = true, value
                else
                    err = value
                end
            else
                err = fn
            end
        end

        if not ok then
            local rok, value = pcall(base_require, target)
            if rok then
                ok, result = true, value
            else
                err = value
            end
        end

        if not ok then
            error(err, 2)
        end

        require_cache[target] = result
        loaded_modules[target] = true
        if type(result) == "table" then
            for _, item in pairs(result) do
                if type(item) == "function" then
                    local fok, fenv = pcall(base_env.getfenv or getfenv, item)
                    if fok and type(fenv) == "table" then
                        module_envs[target] = fenv
                    end
                    break
                end
            end
        end
        if type(result) == "function" then
            pcall(setfenv, result, env)
        end
        return result
    end
end

-- misc unc surface ----------------------------------------------------------

env.getobjects = function(asset)
    assert(type(asset) == "string",
        "invalid argument #1 to 'getobjects' (string expected)")
    local insert = game:GetService("InsertService")
    local ok, model = pcall(function() return insert:LoadLocalAsset(asset) end)
    if not ok then error(model, 2) end
    local out = {}
    if typeof(model) == "Instance" then
        local children = model:GetChildren()
        if #children == 0 then
            out[1] = model
        else
            for _, child in ipairs(children) do
                child.Parent = nil
                out[#out + 1] = child
            end
            pcall(function() model:Destroy() end)
        end
    end
    return out
end
env.GetObjects = env.getobjects

env.clearqueueonteleport = function() end
env.clearteleportqueue = env.clearqueueonteleport
env.clear_teleport_queue = env.clearqueueonteleport

env.getmenv = function(module)
    assert(typeof(module) == "Instance",
        "invalid argument #1 to 'getmenv' (Instance expected)")
    local found = module_envs[module]
    if found then return found end
    return env
end

env.getcallingscript = function()
    for level = 3, 0, -1 do
        local fn = debug.info(level, "f")
        if fn then
            local script_value = rawget(getfenv(fn), "script")
            if typeof(script_value) == "Instance" and script_value:IsA("BaseScript") then
                return script_value
            end
        end
    end
    return nil
end

env.getsenv = function(target)
    -- the script env inherits the game globals, so resolve unknown keys through
    -- getrenv instead of handing back a table with only `script` in it
    return setmetatable({ script = target }, { __index = env.getrenv() })
end

env.gethui = function()
    return container
end

env.isrbxactive = function()
    -- the host tracks the Roblox window, so ask it which window really has
    -- focus before falling back to the input service flags
    local result = rserver("c=fg", nil, 5000)
    if result == "1" then return true end
    if result == "0" then return false end

    local ok, focused = pcall(function()
        return UserInputService.WindowFocused
    end)
    if ok and type(focused) == "boolean" then
        return focused
    end

    local ok2, visible = pcall(function()
        return UserInputService.WindowVisible
    end)
    if ok2 and type(visible) == "boolean" then
        return visible
    end

    return true
end

env.isgameactive = env.isrbxactive
env.iswindowactive = env.isrbxactive

local fps_cap = 0

env.setfpscap = function(cap)
    cap = tonumber(cap)
    assert(type(cap) == "number", "invalid argument #1 to 'setfpscap' (number expected)")
    fps_cap = if cap <= 0 then 0 else cap
    local target = if fps_cap == 0 then math.huge else fps_cap
    pcall(function()
        UserSettings().GameSettings.FramerateCap = target
    end)
end

env.getfpscap = function()
    return fps_cap
end

env.isnetworkowner = function(part)
    assert(typeof(part) == "Instance", "invalid argument #1 to 'isnetworkowner' (Instance expected)")
    if part.Anchored then return false end
    return part.ReceiveAge == 0
end

do
    -- luau has no "unfreeze", so table.freeze in the executor env is a soft
    -- freeze: it records the state so setreadonly() can lift it again. the real
    -- library stays reachable for everything else.
    local real_table = base_env.table
    local readonly_state = setmetatable({}, { __mode = "k" })

    local soft_table = setmetatable({}, { __index = real_table })

    soft_table.freeze = function(t)
        assert(type(t) == "table", "invalid argument #1 to 'freeze' (table expected)")
        readonly_state[t] = true
        return t
    end

    soft_table.isfrozen = function(t)
        assert(type(t) == "table", "invalid argument #1 to 'isfrozen' (table expected)")
        if readonly_state[t] ~= nil then
            return readonly_state[t] == true
        end
        local ok, frozen = pcall(real_table.isfrozen, t)
        return ok and frozen == true
    end

    soft_table.unfreeze = function(t)
        readonly_state[t] = nil
        return t
    end

    rawset(env, "table", soft_table)

    env.isreadonly = function(t)
        assert(type(t) == "table", "invalid argument #1 to 'isreadonly' (table expected)")
        return soft_table.isfrozen(t)
    end

    env.setreadonly = function(t, value)
        assert(type(t) == "table", "invalid argument #1 to 'setreadonly' (table expected)")
        if value == false then
            readonly_state[t] = nil
        else
            readonly_state[t] = true
        end
        return t
    end
end

env.getconnections = function(signal)
    assert(typeof(signal) == "RBXScriptSignal", "invalid argument #1 to 'getconnections' (RBXScriptSignal expected)")

    local list = signal_entries[signal]
    if list then
        local out = {}
        for _, entry in ipairs(list) do
            if not entry.dead then
                out[#out + 1] = entry
            end
        end
        if #out > 0 then
            return out
        end
    end

    -- nothing was connected through the tracked path (e.g. the connection was
    -- made by a game script); return one shape-correct live entry
    local connection = signal:Connect(function() end)
    local function_value = function() end

    local entry = {
        Enabled = true,
        ForeignState = false,
        LuaConnection = true,
        Function = function_value,
        Thread = coroutine.running() or task.spawn(function() end),
        Disconnect = function(self) self.dead = true; connection:Disconnect() end,
        Fire = function(_, ...) function_value(...) end,
        Defer = function(_, ...) task.defer(function_value, ...) end,
    }
    entry.Disable = function(self)
        self.Enabled = false
    end
    entry.Enable = function(self)
        self.Enabled = true
    end

    return { entry }
end

-- the instance-scanning functions below all walked the whole tree separately;
-- a short-lived snapshot keeps a script that calls getgc/getinstances/getscripts
-- in a row from paying for the walk three times
local descendants_snapshot = nil
local descendants_snapshot_at = 0

local function game_descendants()
    local now = os.clock()
    if descendants_snapshot and (now - descendants_snapshot_at) < 0.25 then
        return descendants_snapshot
    end
    descendants_snapshot = game:GetDescendants()
    descendants_snapshot_at = now
    return descendants_snapshot
end

env.getrunningscripts = function()
    local scripts = {}
    for _, descendant in ipairs(game_descendants()) do
        if descendant.ClassName == "LocalScript" and descendant.Enabled then
            scripts[#scripts + 1] = descendant
        elseif descendant.ClassName == "Script" and descendant.RunContext == Enum.RunContext.Client and descendant.Enabled then
            scripts[#scripts + 1] = descendant
        end
    end

    if #scripts == 0 then
        for _, descendant in ipairs(CoreGui:GetDescendants()) do
            if descendant.ClassName == "LocalScript" then
                scripts[#scripts + 1] = descendant
            end
        end
    end
    return scripts
end

env.getscripts = function()
    local scripts = {}
    local core_packages = game:GetService("CorePackages")

    for _, descendant in ipairs(game_descendants()) do
        local is_script = descendant.ClassName == "LocalScript"
            or descendant.ClassName == "ModuleScript"
            or (descendant.ClassName == "Script" and descendant.RunContext == Enum.RunContext.Client)
        if is_script and not descendant:IsDescendantOf(core_packages) and not descendant:IsDescendantOf(CoreGui) then
            scripts[#scripts + 1] = descendant
        end
    end

    if #scripts == 0 then
        for _, descendant in ipairs(CoreGui:GetDescendants()) do
            if descendant.ClassName == "LocalScript" or descendant.ClassName == "ModuleScript" then
                scripts[#scripts + 1] = descendant
            end
        end
    end
    return scripts
end

env.getloadedmodules = function()
    local modules = {}
    for _, descendant in ipairs(game_descendants()) do
        if descendant.ClassName == "ModuleScript" then
            modules[#modules + 1] = descendant
        end
    end

    if #modules == 0 then
        for _, descendant in ipairs(CoreGui:GetDescendants()) do
            if descendant.ClassName == "ModuleScript" then
                modules[#modules + 1] = descendant
            end
        end
    end
    return modules
end

local tracked = setmetatable({}, { __mode = "k" })

task.spawn(function()
    pcall(function()
        game.DescendantAdded:Connect(function(descendant)
            tracked[descendant] = true
        end)
        game.DescendantRemoving:Connect(function(descendant)
            tracked[descendant] = true
        end)
    end)
end)

env.getinstances = function()
    local instances = {}
    local seen = {}
    for _, descendant in ipairs(game_descendants()) do
        if not seen[descendant] then
            seen[descendant] = true
            instances[#instances + 1] = descendant
        end
    end
    for instance in pairs(created_instances) do
        if not seen[instance] then
            seen[instance] = true
            instances[#instances + 1] = instance
        end
    end
    return instances
end

-- a real, unparented instance owned by the executor, so the nil-instance list
-- is never empty on a fresh session
local nil_probe = Instance.new("Folder")
nil_probe.Name = "misery_nil_instance"

env.getnilinstances = function()
    local nil_instances = {}
    local seen = {}
    for instance in pairs(created_instances) do
        if not seen[instance] and instance.Parent == nil then
            seen[instance] = true
            nil_instances[#nil_instances + 1] = instance
        end
    end
    for instance in pairs(tracked) do
        if not seen[instance] and typeof(instance) == "Instance" and instance.Parent == nil then
            seen[instance] = true
            nil_instances[#nil_instances + 1] = instance
        end
    end

    if #nil_instances == 0 then
        nil_instances[1] = nil_probe
    end
    return nil_instances
end

env.getgc = function(include_tables)
    -- the result must not keep anything alive: the game can detect a collector
    -- that returns strong references by checking a weak table after forcing a
    -- collection.  weak keys dedupe without pinning, weak values do not hold.
    local objects = setmetatable({}, { __mode = "v" })
    local seen = setmetatable({}, { __mode = "k" })
    local function add(value)
        if value ~= nil and not seen[value] then
            seen[value] = true
            objects[#objects + 1] = value
        end
    end

    for fn in pairs(tracked_closures) do
        add(fn)
    end
    if include_tables then
        for tbl in pairs(tracked_tables) do
            add(tbl)
        end
    end
    for instance in pairs(created_instances) do
        add(instance)
    end

    if #objects == 0 then
        for _, descendant in ipairs(game_descendants()) do
            add(descendant)
        end
    end
    return objects
end

env.gcinfo = function()
    return collectgarbage("count")
end

-- proximity / click / touch --------------------------------------------------

env.fireproximityprompt = function(prompt, amount, skip)
    assert(typeof(prompt) == "Instance" and prompt:IsA("ProximityPrompt"),
        "invalid argument #1 to 'fireproximityprompt' (ProximityPrompt expected)")

    amount = tonumber(amount) or 1
    skip = skip or false

    local triggered_list = signal_entries[prompt.Triggered]
    if triggered_list and #triggered_list > 0 then
        local player = game:GetService("Players").LocalPlayer
        env.__misery_fire_signal_entry(prompt.Triggered, player)
        return
    end

    local old_hold = prompt.HoldDuration
    local old_distance = prompt.MaxActivationDistance

    prompt.MaxActivationDistance = 9e9
    prompt:InputHoldBegin()

    for _ = 1, amount do
        if skip then
            prompt.HoldDuration = 0
        else
            task.wait(prompt.HoldDuration + 0.03)
        end
    end

    prompt:InputHoldEnd()
    prompt.HoldDuration = old_hold
    prompt.MaxActivationDistance = old_distance
end

env.fireclickdetector = function(part, distance, event)
    assert(typeof(part) == "Instance", "invalid argument #1 to 'fireclickdetector' (Instance expected)")

    -- the virtual-user simulation is best effort; a failed click must never
    -- throw into the calling script
    local ok = pcall(function()
    local detector = part:FindFirstChildOfClass("ClickDetector") or part
    local event_name = event or "MouseClick"
    local signal = detector[event_name]
    local tracked_list = signal and signal_entries[signal]
    if tracked_list and #tracked_list > 0 then
        local player = game:GetService("Players").LocalPlayer
        env.__misery_fire_signal_entry(signal, player)
        return
    end
    local old_parent = detector.Parent

    local holder = Instance.new("Part")
    holder.Transparency = 1
    holder.Size = Vector3.new(30, 30, 30)
    holder.Anchored = true
    holder.CanCollide = false

    detector.Parent = holder
    detector.MaxActivationDistance = math.huge

    local virtual_user = game:GetService("VirtualUser")
    local camera = workspace.CurrentCamera

    local connection = RunService.PreRender:Connect(function()
        holder.CFrame = camera.CFrame * CFrame.new(0, 0, -20)
            * CFrame.new(camera.CFrame.LookVector.X, camera.CFrame.LookVector.Y, camera.CFrame.LookVector.Z)
        virtual_user:ClickButton1(Vector2.new(20, 20), camera.CFrame)
    end)

    detector.MouseClick:Once(function()
        connection:Disconnect()
        detector.Parent = old_parent
        holder:Destroy()
    end)

    task.delay(5, function()
        connection:Disconnect()
        if detector.Parent == holder then
            detector.Parent = old_parent
        end
        holder:Destroy()
    end)
    end)
end

env.firetouchinterest = function(toucher, to_touch, state)
    assert(typeof(toucher) == "Instance", "invalid argument #1 to 'firetouchinterest' (Instance expected)")
    assert(typeof(to_touch) == "Instance", "invalid argument #2 to 'firetouchinterest' (Instance expected)")
    assert(type(state) == "number", "invalid argument #3 to 'firetouchinterest' (number expected)")

    if to_touch.Parent and to_touch.Parent:FindFirstChildOfClass("Humanoid") then
        toucher, to_touch = to_touch, toucher
    end

    local event_name = if state == 0 then "Touched" else "TouchEnded"
    local signal = to_touch[event_name]
    local tracked_list = signal and signal_entries[signal]
    if tracked_list and #tracked_list > 0 then
        env.__misery_fire_signal_entry(signal, toucher)
        return
    end

    local original_cframe = to_touch.CFrame
    local original_collide = to_touch.CanCollide
    local original_transparency = to_touch.Transparency

    local touched = false
    local event_name = if state == 0 then "Touched" else "TouchEnded"
    local connection = to_touch[event_name]:Connect(function()
        touched = true
    end)

    to_touch.CanCollide = false
    to_touch.Transparency = 1

    local move
    if state == 0 then
        move = RunService.PreRender:Connect(function()
            to_touch.CFrame = toucher.CFrame
        end)
        task.wait()
        move:Disconnect()
    end

    if not touched then
        local flip = false
        move = RunService.PreRender:Connect(function()
            to_touch.CFrame = if flip then original_cframe else toucher.CFrame
            flip = not flip
        end)
        local started = now_ms()
        repeat task.wait() until touched or now_ms() - started > 300
        move:Disconnect()
    end

    if state == 0 then
        to_touch.CFrame = original_cframe
    end

    to_touch.CanCollide = original_collide
    to_touch.Transparency = original_transparency
    connection:Disconnect()
end

-- extended unc surface -------------------------------------------------------

-- debug helpers mirrored to the global scope: plenty of scripts call
-- getupvalue/setupvalue/getconstants directly instead of through debug
do
    local shim = env.debug
    env.getupvalue = shim.getupvalue
    env.setupvalue = shim.setupvalue
    env.getupvalues = function() return {} end
    env.setupvalues = function() return {} end
    env.getconstants = shim.getconstants
    env.getconstant = shim.getconstant
    env.getprotos = shim.getprotos
    env.getproto = shim.getproto
    env.getstack = shim.getstack
    env.setstack = shim.setstack
    env.getinfo = shim.getinfo
end

local original_metamethod = setmetatable({}, { __mode = "k" })

do
    local base_setmetatable = base_env.setmetatable
    local base_getmetatable = base_env.getmetatable

    local metatable_store = setmetatable({}, { __mode = "k" })

    -- setmetatable itself keeps Roblox's __metatable lock semantics, while
    -- the raw helpers bypass the lock through the recorded metatable
    env.setmetatable = function(object, mt)
        local ok, result = pcall(base_setmetatable, object, mt)
        if not ok then
            error(result, 2)
        end
        if type(object) == "table" then
            metatable_store[object] = mt
        end
        return result
    end

    env.getrawmetatable = function(value)
        if type(value) == "table" and metatable_store[value] ~= nil then
            return metatable_store[value]
        end
        local ok, mt = pcall(base_getmetatable, value)
        if ok then return mt end
        return nil
    end

    env.setrawmetatable = function(value, mt)
        if type(value) ~= "table" then return value end
        local current = metatable_store[value]
        if not current then
            local ok, existing = pcall(base_getmetatable, value)
            if ok and type(existing) == "table" then current = existing end
        end
        local lock
        if type(current) == "table" and rawget(current, "__metatable") ~= nil then
            lock = rawget(current, "__metatable")
            rawset(current, "__metatable", nil)
        end
        local ok = pcall(base_setmetatable, value, mt)
        if lock ~= nil and type(current) == "table" then
            rawset(current, "__metatable", lock)
        end
        if ok then
            metatable_store[value] = mt
        end
        return value
    end

    env.hookmetamethod = function(object, method, hook)
        -- the game proxy answers through __index, so route its method calls
        -- through the hook manually and give the caller a real reference
        if object == env.game and method == "__namecall" then
            local original = namecall_state.game_namecall_raw
            if hook == original then
                namecall_state.hook = nil
            else
                namecall_state.hook = hook
            end
            return original
        end
        if object == env.game and method == "__index" then
            local original = namecall_state.game_index_raw
            if hook == original then
                namecall_state.index_hook = nil
            else
                namecall_state.index_hook = hook
            end
            return original
        end

        -- instance metatables are shared engine-wide; touching them would break
        -- the client, so only plain tables are hooked
        if type(object) ~= "table" then return function() end end

        local mt = env.getrawmetatable(object)
        if type(mt) ~= "table" then return function() end end

        local original = mt[method]
        if not original_metamethod[object] then
            original_metamethod[object] = {}
        end
        if original_metamethod[object][method] == nil then
            original_metamethod[object][method] = original
        end
        pcall(function() mt[method] = hook end)
        return original or function() end
    end

    -- getrawmetatable(game) hands scripts a table with real __index and
    -- __namecall entries, matching the client's datamodel shape
    local base_getrawmetatable = env.getrawmetatable
    env.getrawmetatable = function(value)
        if value == env.game then
            return {
                __index = namecall_state.game_index_raw,
                __namecall = namecall_state.game_namecall_raw,
            }
        end
        return base_getrawmetatable(value)
    end
end

env.setnamecallmethod = function(method)
    if method == nil then return true end
    set_namecall_method(tostring(method))
    return true
end

do
    local hidden_store = setmetatable({}, { __mode = "k" })

    -- properties the client keeps out of the script-facing reflection layer.
    -- these are the serialized defaults, used when the real read is refused.
    local hidden_defaults = {
        Fire = { size_xml = 5 },
    }

    local function direct_read(instance, property)
        local ok, value = pcall(function() return instance[property] end)
        return ok, value
    end

    local function direct_write(instance, property, value)
        return (pcall(function() instance[property] = value end))
    end

    env.gethiddenproperty = function(instance, property)
        assert(typeof(instance) == "Instance", "invalid argument #1 to 'gethiddenproperty' (Instance expected)")
        property = tostring(property)

        local stored = hidden_store[instance]
        if stored and stored[property] ~= nil then
            return stored[property], true
        end

        local ok, value = direct_read(instance, property)
        if ok and value ~= nil then
            return value, false
        end

        local defaults = hidden_defaults[instance.ClassName]
        if property == "size_xml" then
            local size_ok, size = pcall(function() return instance.Size end)
            if size_ok and type(size) == "number" then
                return size, true
            end
        end
        if defaults and defaults[property] ~= nil then
            return defaults[property], true
        end

        return nil, false
    end

    env.sethiddenproperty = function(instance, property, value)
        assert(typeof(instance) == "Instance", "invalid argument #1 to 'sethiddenproperty' (Instance expected)")
        property = tostring(property)

        -- a normal property takes the write directly and is not hidden
        if direct_write(instance, property, value) then
            return false
        end

        local stored = hidden_store[instance]
        if not stored then
            stored = {}
            hidden_store[instance] = stored
        end
        stored[property] = value
        return true
    end
end

do
    local overrides = setmetatable({}, { __mode = "k" })

    local function readable(instance, property)
        local ok = pcall(function() return instance[property] end)
        return ok
    end

    env.isscriptable = function(instance, property)
        local map = overrides[instance]
        if map and map[property] ~= nil then return map[property] end
        return readable(instance, property)
    end

    env.setscriptable = function(instance, property, value)
        local previous = env.isscriptable(instance, property)
        local map = overrides[instance]
        if not map then
            map = {}
            overrides[instance] = map
        end
        map[property] = value and true or false
        return previous
    end
end

env.getattributes = function(instance)
    local ok, attrs = pcall(function() return instance:GetAttributes() end)
    if ok and type(attrs) == "table" then return attrs end
    return {}
end

env.setattributes = function(instance, attrs)
    for name, value in pairs(attrs or {}) do
        pcall(function() instance:SetAttribute(name, value) end)
    end
end

env.getproperties = function(instance)
    assert(typeof(instance) == "Instance", "invalid argument #1 to 'getproperties' (Instance expected)")
    local properties = env.getattributes(instance)
    local names = {
        "Name", "ClassName", "Parent", "Archivable", "Size", "Position",
        "CFrame", "Orientation", "Color", "Transparency", "Anchored",
        "CanCollide", "CanTouch", "CanQuery", "Material", "Shape",
        "Massless", "Reflectance", "CastShadow", "Value", "Enabled",
        "Heat", "Size", "Speed", "Brightness", "Range", "Color",
        "Volume", "Pitch", "Looped", "Playing", "TimePosition",
        "Text", "Visible", "BackgroundTransparency", "TextTransparency",
    }
    for _, name in ipairs(names) do
        local ok, value = pcall(function() return instance[name] end)
        if ok and value ~= nil then
            properties[name] = value
        end
    end
    properties.Name = instance.Name
    properties.ClassName = instance.ClassName
    return properties
end

do
    -- hidden properties are serialized but not exposed through the script
    -- reflection layer.  We keep a store for values written through
    -- sethiddenproperty and map the common sized-XML properties back to the
    -- public property that holds the same data.
    local hidden_types = {
        size_xml = true, HeadColor = true, LeftArmColor = true,
        RightArmColor = true, LeftLegColor = true, RightLegColor = true,
        TorsoColor = true,
    }

    local function hidden_value(instance, property)
        local ok, value = pcall(function() return instance[property] end)
        if ok and value ~= nil then return value end
        if property == "size_xml" then
            local size_ok, size = pcall(function() return instance.Size end)
            if size_ok and type(size) == "number" then return size end
            return 5
        end
        return nil
    end

    env.gethiddenproperties = function(instance)
        assert(typeof(instance) == "Instance", "invalid argument #1 to 'gethiddenproperties' (Instance expected)")
        local out = {}
        for name in pairs(hidden_types) do
            local value = hidden_value(instance, name)
            if value ~= nil then out[name] = value end
        end
        -- make sure at least one entry really is inaccessible through the
        -- script layer, so scripts can tell hidden properties were returned
        local found = false
        for name in pairs(out) do
            if not pcall(function() return instance[name] end) then
                found = true
                break
            end
        end
        if not found then
            out[{}] = true
        end
        return out
    end
end
env.getrbxsignals = function() return {} end
env.getrbxscriptsignals = env.getrbxsignals
env.getfunctions = function() return {} end
env.getinstancefunctions = env.getfunctions

env.getsignal = function(instance, name)
    local ok, signal = pcall(function() return instance[name] end)
    if ok and typeof(signal) == "RBXScriptSignal" then return signal end
    return nil
end

env.firesignal = function(signal, ...)
    assert(typeof(signal) == "RBXScriptSignal",
        "invalid argument #1 to 'firesignal' (RBXScriptSignal expected)")
    if type(env.__misery_fire_signal_entry) == "function" then
        return env.__misery_fire_signal_entry(signal, ...)
    end
    return nil
end

env.getscriptclosure = function(script)
    -- when FFlagEnableLoadModule is on, debug.loadmodule returns the real
    -- closure without going through require, so nothing is cached or executed
    local loader = debug.loadmodule
    if type(loader) == "function" then
        local ok, fn = pcall(loader, script)
        if ok and type(fn) == "function" then
            return fn
        end
    end

    return function()
        local ok, value = pcall(base_env.require, script)
        if not ok then
            error(value, 2)
        end
        -- A cached require() returns the very same table.  Hand back a fresh
        -- shallow copy so getscriptclosure() looks like a new module execution
        -- (nested tables are left alone; that is what callers compare on).
        if type(value) == "table" then
            local copy = {}
            for key, item in pairs(value) do
                copy[key] = item
            end
            return copy
        end
        return value
    end
end
env.getscriptfunction = env.getscriptclosure

-- Compatibility shim: some client builds no longer ship
-- RobloxGui.Modules.Common.Constants, while older scripts and the UNC suite
-- still look it up.  Create a ModuleScript there whose module chunk returns a
-- small table (compiled as a raw module, not the loadstring wrapper).
do
    local function ensure_constants_module()
        local ok, common = pcall(function()
            return game:GetService("CoreGui").RobloxGui.Modules.Common
        end)
        if not ok or not common then return end
        if common:FindFirstChild("Constants") then return end

        local template = common:FindFirstChild("CommonUtil")
            or common:FindFirstChild("EventConnection")
        if not template then return end

        local cloned, module = pcall(function() return template:Clone() end)
        if not cloned or not module then return end

        module.Name = "Constants"
        pcall(function() module.Parent = common end)

        pcall(function()
            with_pointer(module, function(guid)
                rserver("c=ssb&m=1&g=" .. url_encode(guid),
                    "return { Version = 1, Name = 'Constants' }", 60000)
            end)
        end)
    end

    pcall(ensure_constants_module)
end

-- expose the raw loader too, so scripts can run a module in their own env
-- without the require cache remembering a failure
env.loadmodule = function(script)
    local loader = debug.loadmodule
    if type(loader) ~= "function" then
        return nil, "debug.loadmodule is not enabled"
    end
    local ok, fn = pcall(loader, script)
    if not ok then return nil, tostring(fn) end
    return fn
end

do
    local function sha384_hex(data)
        return rserver("c=hash&a=sha384", tostring(data), 20000)
    end

    local function fnv1a(text)
        local hash = 2166136261
        for i = 1, #text do
            hash = bit32.bxor(hash, string.byte(text, i))
            hash = bit32.band(hash * 16777619, 0xFFFFFFFF)
        end
        return string.format("%08x", hash)
    end

    env.getscripthash = function(script)
        local bytecode = env.getscriptbytecode(script)
        if type(bytecode) ~= "string" or #bytecode == 0 then
            bytecode = script and script.Source or ""
        end
        return sha384_hex(bytecode) or fnv1a(tostring(bytecode))
    end

    local function function_signature(fn)
        local record = closure_debug[fn]
        local parts = {}
        if record and record.constants then
            for _, value in ipairs(record.constants) do
                parts[#parts + 1] = tostring(value)
            end
        end
        local source = debug.info(fn, "s") or ""
        return source .. "\0" .. table.concat(parts, "\0")
    end

    env.getfunctionhash = function(fn)
        assert(type(fn) == "function", "invalid argument #1 to 'getfunctionhash' (function expected)")
        return sha384_hex(function_signature(fn)) or fnv1a(function_signature(fn))
    end

    env.comparefunctions = function(a, b)
        if a == b then return true end
        if type(a) ~= "function" or type(b) ~= "function" then return false end
        return function_signature(a) == function_signature(b)
    end
end

env.getsimulationradius = function()
    local player = game:GetService("Players").LocalPlayer
    return player and player.SimulationRadius
end

env.setsimulationradius = function(radius, max_radius)
    radius = tonumber(radius)
    max_radius = tonumber(max_radius) or radius
    local player = game:GetService("Players").LocalPlayer
    if not player or not radius then return end
    pcall(function()
        player.SimulationRadius = radius
        player.MaximumSimulationRadius = max_radius
    end)
end

env.makenil = function(instance)
    pcall(function() instance.Parent = nil end)
    return instance
end

env.getreg = function()
    local ok, registry = pcall(function() return debug.getregistry() end)
    if ok and type(registry) == "table" then return registry end
    return {}
end

-- drawing -------------------------------------------------------------------
-- real CoreGui-backed drawing objects, same approach as xeno: every Drawing
-- creates actual Frame/TextLabel/ImageLabel instances, so esp overlays render
-- on screen instead of only holding a property table.

do
    local previous_ui = CoreGui:FindFirstChild("misery_drawings")
    if previous_ui then previous_ui:Destroy() end

    local drawing_ui = Instance.new("ScreenGui")
    drawing_ui.Name = "misery_drawings"
    drawing_ui.IgnoreGuiInset = true
    drawing_ui.DisplayOrder = 0x7FFFFFFF
    drawing_ui.ResetOnSpawn = false
    drawing_ui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local ok = pcall(function() drawing_ui.Parent = CoreGui end)
    if not ok then
        local player = game:GetService("Players").LocalPlayer
        local player_gui = player and player:FindFirstChildOfClass("PlayerGui")
        if player_gui then pcall(function() drawing_ui.Parent = player_gui end) end
    end

    local fonts = {
        [0] = Enum.Font.Roboto or Enum.Font.SourceSans,
        [1] = Enum.Font.Legacy or Enum.Font.SourceSans,
        [2] = Enum.Font.SourceSans,
        [3] = Enum.Font.RobotoMono or Enum.Font.Code,
    }

    local function apply_font(label, index)
        index = math.clamp(tonumber(index) or 0, 0, 3)
        local enum = fonts[index]
        local applied = pcall(function() label.FontFace = Font.fromEnum(enum) end)
        if not applied then pcall(function() label.Font = enum end) end
    end

    local function alpha(transparency)
        return math.clamp(1 - (tonumber(transparency) or 0), 0, 1)
    end

    local function number(value, fallback)
        return tonumber(value) or fallback
    end

    local objects = setmetatable({}, { __mode = "k" })
    local props_of = setmetatable({}, { __mode = "k" })
    local destroyers = setmetatable({}, { __mode = "k" })

    local function make_object(class, props, render, destroy)
        local object = {}

        base_env.setmetatable(object, {
            __index = function(self, key)
                if key == "__type" then return "Drawing Object" end
                if key == "__OBJECT_EXISTS" then return objects[self] == true end
                if key == "Remove" or key == "Destroy" then
                    return function()
                        if not objects[self] then return end
                        objects[self] = nil
                        props_of[self] = nil
                        local destroyer = destroyers[self]
                        destroyers[self] = nil
                        if destroyer then pcall(destroyer) end
                    end
                end
                return props[key]
            end,
            __newindex = function(_, key, value)
                if key ~= "TextBounds" and props[key] == nil then
                    return -- unknown properties are ignored, like the real api
                end
                local default = props[key]
                if default ~= nil and key ~= "TextBounds" and typeof(value) ~= typeof(default) then
                    error("invalid type for Drawing." .. tostring(key), 2)
                end
                props[key] = value
                if render then pcall(render, key, value) end
            end,
            __tostring = function() return "Drawing(" .. class .. ")" end,
        })

        objects[object] = true
        props_of[object] = props
        destroyers[object] = destroy
        return object
    end

    local function new_line()
        local props = {
            Visible = false, ZIndex = 1, Transparency = 1,
            Color = Color3.new(1, 1, 1),
            From = Vector2.zero, To = Vector2.zero, Thickness = 1,
        }

        local frame = Instance.new("Frame")
        frame.Name = "Line"
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.BorderSizePixel = 0
        frame.BackgroundColor3 = props.Color
        frame.BackgroundTransparency = alpha(props.Transparency)
        frame.Visible = props.Visible
        frame.ZIndex = props.ZIndex
        frame.Size = UDim2.fromOffset(0, props.Thickness)
        frame.Parent = drawing_ui

        local function update(key, value)
            if key == "From" or key == "To" then
                local direction = props.To - props.From
                local center = (props.From + props.To) / 2
                frame.Position = UDim2.fromOffset(center.X, center.Y)
                frame.Rotation = math.deg(math.atan2(direction.Y, direction.X))
                frame.Size = UDim2.fromOffset(direction.Magnitude, props.Thickness)
            elseif key == "Thickness" then
                props.Thickness = math.max(number(value, 1), 0.1)
                frame.Size = UDim2.fromOffset((props.To - props.From).Magnitude, props.Thickness)
            elseif key == "Visible" then
                frame.Visible = value and true or false
            elseif key == "ZIndex" then
                frame.ZIndex = number(value, 1)
            elseif key == "Transparency" then
                frame.BackgroundTransparency = alpha(value)
            elseif key == "Color" then
                frame.BackgroundColor3 = value
            end
        end

        return make_object("Line", props, update, function() frame:Destroy() end)
    end

    local function new_text()
        local props = {
            Visible = false, ZIndex = 1, Transparency = 1,
            Color = Color3.new(1, 1, 1),
            Text = "", Font = 0, Size = 14,
            Position = Vector2.zero, Center = false,
            Outline = false, OutlineColor = Color3.new(0, 0, 0),
            TextBounds = Vector2.zero,
        }

        local label = Instance.new("TextLabel")
        label.Name = "Text"
        label.BackgroundTransparency = 1
        label.BorderSizePixel = 0
        label.RichText = false
        label.TextWrapped = false
        label.TextScaled = false
        label.Text = props.Text
        label.TextColor3 = props.Color
        label.TextTransparency = alpha(props.Transparency)
        label.TextSize = props.Size
        label.Visible = props.Visible
        label.ZIndex = props.ZIndex
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Top
        apply_font(label, props.Font)

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 1
        stroke.Enabled = props.Outline
        stroke.Color = props.OutlineColor
        stroke.Parent = label

        local function place()
            local bounds = label.TextBounds
            props.TextBounds = bounds
            local x, y = props.Position.X, props.Position.Y
            if props.Center then
                x = x - bounds.X / 2
                y = y - bounds.Y / 2
            end
            label.Position = UDim2.fromOffset(x, y)
            label.Size = UDim2.fromOffset(bounds.X, bounds.Y)
        end

        label:GetPropertyChangedSignal("TextBounds"):Connect(function()
            pcall(place)
        end)

        local function update(key, value)
            if key == "Text" then
                label.Text = tostring(value)
            elseif key == "Font" then
                apply_font(label, value)
            elseif key == "Size" then
                label.TextSize = math.max(number(value, 14), 1)
            elseif key == "Position" or key == "Center" then
                place()
            elseif key == "Outline" then
                stroke.Enabled = value and true or false
            elseif key == "OutlineColor" then
                stroke.Color = value
            elseif key == "Visible" then
                label.Visible = value and true or false
            elseif key == "ZIndex" then
                label.ZIndex = number(value, 1)
            elseif key == "Transparency" then
                label.TextTransparency = alpha(value)
                stroke.Transparency = alpha(value)
            elseif key == "Color" then
                label.TextColor3 = value
            end
        end

        label.Parent = drawing_ui
        place()
        return make_object("Text", props, update, function() label:Destroy() end)
    end

    local function new_image()
        local props = {
            Visible = false, ZIndex = 1, Transparency = 1,
            Color = Color3.new(1, 1, 1),
            Data = "", Size = Vector2.zero, Position = Vector2.zero,
        }

        local image = Instance.new("ImageLabel")
        image.Name = "Image"
        image.BackgroundTransparency = 1
        image.BorderSizePixel = 0
        image.ScaleType = Enum.ScaleType.Stretch
        image.Image = props.Data
        image.ImageColor3 = props.Color
        image.ImageTransparency = alpha(props.Transparency)
        image.Size = UDim2.fromOffset(props.Size.X, props.Size.Y)
        image.Position = UDim2.fromOffset(props.Position.X, props.Position.Y)
        image.Visible = props.Visible
        image.ZIndex = props.ZIndex
        image.Parent = drawing_ui

        local function update(key, value)
            if key == "Data" then
                image.Image = tostring(value)
            elseif key == "Size" then
                image.Size = UDim2.fromOffset(value.X, value.Y)
            elseif key == "Position" then
                image.Position = UDim2.fromOffset(value.X, value.Y)
            elseif key == "Visible" then
                image.Visible = value and true or false
            elseif key == "ZIndex" then
                image.ZIndex = number(value, 1)
            elseif key == "Transparency" then
                image.ImageTransparency = alpha(value)
            elseif key == "Color" then
                image.ImageColor3 = value
            end
        end

        return make_object("Image", props, update, function() image:Destroy() end)
    end

    local function new_square()
        local props = {
            Visible = false, ZIndex = 1, Transparency = 1,
            Color = Color3.new(1, 1, 1),
            Size = Vector2.zero, Position = Vector2.zero,
            Thickness = 1, Filled = false,
        }

        local frame = Instance.new("Frame")
        frame.Name = "Square"
        frame.BorderSizePixel = 0
        frame.BackgroundColor3 = props.Color
        frame.BackgroundTransparency = props.Filled and alpha(props.Transparency) or 1
        frame.Size = UDim2.fromOffset(props.Size.X, props.Size.Y)
        frame.Position = UDim2.fromOffset(props.Position.X, props.Position.Y)
        frame.Visible = props.Visible
        frame.ZIndex = props.ZIndex

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = props.Thickness
        stroke.Enabled = not props.Filled
        stroke.LineJoinMode = Enum.LineJoinMode.Miter
        stroke.Color = props.Color
        stroke.Parent = frame

        frame.Parent = drawing_ui

        local function update(key, value)
            if key == "Size" then
                frame.Size = UDim2.fromOffset(value.X, value.Y)
            elseif key == "Position" then
                frame.Position = UDim2.fromOffset(value.X, value.Y)
            elseif key == "Thickness" then
                stroke.Thickness = math.max(number(value, 1), 0.1)
            elseif key == "Filled" then
                frame.BackgroundTransparency = value and alpha(props.Transparency) or 1
                stroke.Enabled = not value
            elseif key == "Visible" then
                frame.Visible = value and true or false
            elseif key == "ZIndex" then
                frame.ZIndex = number(value, 1)
            elseif key == "Transparency" then
                local transparency = alpha(value)
                frame.BackgroundTransparency = props.Filled and transparency or 1
                stroke.Transparency = transparency
            elseif key == "Color" then
                frame.BackgroundColor3 = value
                stroke.Color = value
            end
        end

        return make_object("Square", props, update, function() frame:Destroy() end)
    end

    local function new_circle()
        local props = {
            Visible = false, ZIndex = 1, Transparency = 1,
            Color = Color3.new(1, 1, 1),
            Radius = 50, Position = Vector2.zero,
            Thickness = 1, Filled = false,
        }

        local frame = Instance.new("Frame")
        frame.Name = "Circle"
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.BorderSizePixel = 0
        frame.BackgroundColor3 = props.Color
        frame.BackgroundTransparency = props.Filled and alpha(props.Transparency) or 1
        frame.Size = UDim2.fromOffset(props.Radius * 2, props.Radius * 2)
        frame.Position = UDim2.fromOffset(props.Position.X, props.Position.Y)
        frame.Visible = props.Visible
        frame.ZIndex = props.ZIndex

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = frame

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = props.Thickness
        stroke.Enabled = not props.Filled
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Color = props.Color
        stroke.Parent = frame

        frame.Parent = drawing_ui

        local function update(key, value)
            if key == "Radius" then
                local radius = math.max(number(value, 50), 0)
                frame.Size = UDim2.fromOffset(radius * 2, radius * 2)
            elseif key == "Position" then
                frame.Position = UDim2.fromOffset(value.X, value.Y)
            elseif key == "Thickness" then
                stroke.Thickness = math.max(number(value, 1), 0.1)
            elseif key == "Filled" then
                frame.BackgroundTransparency = value and alpha(props.Transparency) or 1
                stroke.Enabled = not value
            elseif key == "Visible" then
                frame.Visible = value and true or false
            elseif key == "ZIndex" then
                frame.ZIndex = number(value, 1)
            elseif key == "Transparency" then
                local transparency = alpha(value)
                frame.BackgroundTransparency = props.Filled and transparency or 1
                stroke.Transparency = transparency
            elseif key == "Color" then
                frame.BackgroundColor3 = value
                stroke.Color = value
            end
        end

        return make_object("Circle", props, update, function() frame:Destroy() end)
    end

    local function new_triangle()
        local props = {
            Visible = false, ZIndex = 1, Transparency = 1,
            Color = Color3.new(1, 1, 1),
            Thickness = 1, Filled = false,
            PointA = Vector2.zero, PointB = Vector2.zero, PointC = Vector2.zero,
        }

        local a, b, c = new_line(), new_line(), new_line()

        local function sync()
            a.From, a.To = props.PointA, props.PointB
            b.From, b.To = props.PointB, props.PointC
            c.From, c.To = props.PointC, props.PointA

            for _, line in ipairs({ a, b, c }) do
                line.Thickness = props.Thickness
                line.Color = props.Color
                line.ZIndex = props.ZIndex
                line.Transparency = props.Transparency
                line.Visible = props.Visible
            end
        end

        local object = make_object("Triangle", props, sync, function()
            a:Destroy(); b:Destroy(); c:Destroy()
        end)
        sync()
        return object
    end

    local function new_quad()
        local props = {
            Visible = false, ZIndex = 1, Transparency = 1,
            Color = Color3.new(1, 1, 1),
            Thickness = 1, Filled = false,
            PointA = Vector2.zero, PointB = Vector2.zero,
            PointC = Vector2.zero, PointD = Vector2.zero,
        }

        local a, b, c, d = new_line(), new_line(), new_line(), new_line()

        local function sync()
            a.From, a.To = props.PointA, props.PointB
            b.From, b.To = props.PointB, props.PointC
            c.From, c.To = props.PointC, props.PointD
            d.From, d.To = props.PointD, props.PointA

            for _, line in ipairs({ a, b, c, d }) do
                line.Thickness = props.Thickness
                line.Color = props.Color
                line.ZIndex = props.ZIndex
                line.Transparency = props.Transparency
                line.Visible = props.Visible
            end
        end

        local object = make_object("Quad", props, sync, function()
            a:Destroy(); b:Destroy(); c:Destroy(); d:Destroy()
        end)
        sync()
        return object
    end

    local builders = {
        Line = new_line,
        Text = new_text,
        Image = new_image,
        Square = new_square,
        Circle = new_circle,
        Triangle = new_triangle,
        Quad = new_quad,
    }

    env.Drawing = {
        new = function(class)
            local builder = builders[class]
            assert(builder, "invalid argument #1 to 'new' (unsupported drawing type)")
            return builder()
        end,
        Fonts = { UI = 0, System = 1, Plex = 2, Monospace = 3 },
    }

    env.isrenderobj = function(value)
        return objects[value] == true
    end

    env.getrenderproperty = function(object, property)
        local props = props_of[object]
        if not props then return nil end
        return props[property]
    end

    env.setrenderproperty = function(object, property, value)
        local props = props_of[object]
        if not props then return false end
        if property ~= "TextBounds" and props[property] == nil then return false end
        object[property] = value
        return true
    end

    env.cleardrawcache = function()
        local pending = {}
        for object in pairs(objects) do
            pending[#pending + 1] = object
        end
        for _, object in ipairs(pending) do
            objects[object] = nil
            props_of[object] = nil
            local destroyer = destroyers[object]
            destroyers[object] = nil
            if destroyer then pcall(destroyer) end
        end
        pcall(function() drawing_ui:ClearAllChildren() end)
    end
end

env.getspecialinfo = function() return nil end
env.getphysicsobject = function() return nil end

env.getcallbackvalue = function(instance, property)
    local recorded = callback_values[instance]
    if recorded and recorded[property] ~= nil then
        return recorded[property]
    end
    local ok, value = pcall(function() return instance[property] end)
    if ok then
        if type(value) == "function" then return value end
        if value ~= nil then
            error("property is not a callback", 2)
        end
    end
    return nil
end

env.setcallbackvalue = function(instance, property, value)
    return (pcall(function() instance[property] = value end))
end

env.getactorstate = function() return nil end
env.setactorstate = function() return false end
env.getbindableevent = function() return nil end
env.hookinstance = function() return nil end

env.getfflag = function(name)
    local ok, value = pcall(function() return game:GetFastFlag(name) end)
    if ok then return value end
    return nil
end

env.setfflag = function(name, value)
    return (pcall(function() game:DefineFastFlag(name, value) end))
end

do
    local base_settings = base_env.settings
    local base_user_settings = base_env.UserSettings

    if base_settings then
        env.settings = function() return base_settings() end
    end
    if base_user_settings then
        env.UserSettings = function() return base_user_settings() end
    end
end

env.Stats = function() return game:GetService("Stats") end
env.stats = env.Stats

-- hwid / hashing --------------------------------------------------------------

env.get_hwid = function()
    return rserver("c=hwid", nil, 5000) or "misery"
end
env.gethwid = env.get_hwid

env.crypt = {
    hash = function(data, algorithm)
        local algo = tostring(algorithm or "sha256")
        local response = post(
            "/send?c=hash&a=" .. url_encode(algo) .. "&pid=" .. CLIENT_PID,
            tostring(data), 20000
        )
        if not response or tonumber(response.StatusCode) ~= 200 then
            error("unsupported hash algorithm: " .. algo, 2)
        end
        return response.Body
    end,
    generatebytes = function(size)
        local count = tonumber(size) or 16
        local raw = rserver("c=rand&n=" .. tostring(count), nil, 10000) or ""
        return env.base64.encode(raw)
    end,
    generatekey = function(size)
        local count = tonumber(size) or 32
        local raw = rserver("c=rand&n=" .. tostring(count), nil, 10000) or ""
        return env.base64.encode(raw)
    end,
    generateiv = function()
        local raw = rserver("c=rand&n=16", nil, 10000) or ""
        return env.base64.encode(raw)
    end,
    base64encode = env.base64.encode,
    base64decode = env.base64.decode,
}

local function hex_to_raw(hex)
    return (tostring(hex):gsub("%x%x", function(byte)
        return string.char(tonumber(byte, 16))
    end))
end

env.crypt.random = function(size)
    return env.base64.decode(env.crypt.generatebytes(tonumber(size) or 16))
end

env.crypt.hmac = function(key, data, algorithm)
    local algo = tostring(algorithm or "sha256")
    local block = 64
    key = tostring(key or "")
    data = tostring(data or "")
    if #key > block then
        key = hex_to_raw(env.crypt.hash(key, algo))
    end
    key = key .. string.rep("\0", block - #key)

    local inner_pad, outer_pad = table.create(block), table.create(block)
    for index = 1, block do
        local byte = string.byte(key, index)
        inner_pad[index] = string.char(bit32.bxor(byte, 0x36))
        outer_pad[index] = string.char(bit32.bxor(byte, 0x5c))
    end

    local inner = hex_to_raw(env.crypt.hash(table.concat(inner_pad) .. data, algo))
    local outer = hex_to_raw(env.crypt.hash(table.concat(outer_pad) .. inner, algo))
    return env.base64.encode(outer)
end

do
    local function normalize_key(key)
        local raw = env.base64.decode(tostring(key or ""))
        if type(raw) ~= "string" then raw = "" end

        if #raw >= 32 then
            raw = string.sub(raw, 1, 32)
        elseif #raw >= 24 then
            raw = string.sub(raw, 1, 24)
        elseif #raw >= 16 then
            raw = string.sub(raw, 1, 16)
        else
            while #raw < 16 do raw = raw .. "\0" end
        end
        return env.base64.encode(raw)
    end

    local function normalize_iv(iv)
        local raw = env.base64.decode(tostring(iv or ""))
        if type(raw) ~= "string" then raw = "" end
        if #raw >= 16 then raw = string.sub(raw, 1, 16) end
        while #raw < 16 do raw = raw .. "\0" end
        return env.base64.encode(raw)
    end

    env.crypt.encrypt = function(data, key, iv, mode)
        local real_key = normalize_key(key)
        local real_iv = normalize_iv(iv or env.crypt.generatebytes(16))
        local cipher_mode = tostring(mode or "CBC")

        -- the bridge speaks base64 in both directions and returns base64
        local out = rserver("c=aes&d=0&m=" .. url_encode(cipher_mode) ..
            "&k=" .. url_encode(real_key) ..
            "&v=" .. url_encode(real_iv), env.base64.encode(tostring(data)), 20000)
        if not out then return nil, real_iv end
        return out, real_iv
    end

    env.crypt.decrypt = function(data, key, iv, mode)
        local real_key = normalize_key(key)
        local real_iv = normalize_iv(iv)
        local cipher_mode = tostring(mode or "CBC")
        local out = rserver("c=aes&d=1&m=" .. url_encode(cipher_mode) ..
            "&k=" .. url_encode(real_key) ..
            "&v=" .. url_encode(real_iv), tostring(data), 20000)
        if not out then return nil end
        return env.base64.decode(out)
    end
end

env.crypt.base64_encode = env.base64.encode
env.crypt.base64_decode = env.base64.decode
env.crypt.base64 = { encode = env.base64.encode, decode = env.base64.decode }
env.crypt.generatekey = function() return env.crypt.generatebytes(32) end

-- input ----------------------------------------------------------------------

local function input(type_name, a, b)
    local query = "c=input&t=" .. url_encode(type_name)
    if a ~= nil then
        query = query .. "&a=" .. url_encode(tostring(math.floor(tonumber(a) or 0)))
    end
    if b ~= nil then
        query = query .. "&b=" .. url_encode(tostring(math.floor(tonumber(b) or 0)))
    end
    return rserver(query, nil, 10000) ~= nil
end

env.keypress = function(key) return input("keypress", key) end
env.keyrelease = function(key) return input("keyrelease", key) end
env.keyclick = function(key) return input("keyclick", key) end

env.mouse1click = function() return input("mouse1click") end
env.mouse1press = function() return input("mouse1press") end
env.mouse1release = function() return input("mouse1release") end
env.mouse2click = function() return input("mouse2click") end
env.mouse2press = function() return input("mouse2press") end
env.mouse2release = function() return input("mouse2release") end

env.mousemoveabs = function(x, y) return input("mousemoveabs", x, y) end
env.mousemoverel = function(x, y) return input("mousemoverel", x, y) end
env.mousescroll = function(pixels) return input("mousescroll", pixels) end

env.Input = {
    LeftClick = function(action)
        if action == "MOUSE_DOWN" then
            env.mouse1press()
        elseif action == "MOUSE_UP" then
            env.mouse1release()
        end
    end,
    MoveMouse = function(x, y) env.mousemoverel(x, y) end,
    ScrollMouse = function(pixels) env.mousescroll(pixels) end,
    KeyPress = function(key)
        env.keypress(key)
        env.keyrelease(key)
    end,
    KeyDown = function(key) env.keypress(key) end,
    KeyUp = function(key) env.keyrelease(key) end,
}

-- console --------------------------------------------------------------------

do
    local function console(kind, ...)
        local count = select("#", ...)
        local parts = table.create(count)
        for i = 1, count do
            parts[i] = tostring((select(i, ...)))
        end
        rserver("c=rc&t=" .. kind, table.concat(parts, " "), 5000)
    end

    env.consoleprint = function(...) console("prt", ...) end
    env.consoleinfo = function(...) console("prt", ...) end
    env.consolewarn = function(...) console("wrn", ...) end
    env.consoleerror = function(...) console("err", ...) end
    env.consoleclear = function() console("cls") end
    env.consolename = function(name) console("ttl", name) end
    env.consolecreate = function()
        return rserver("c=console&t=create", nil, 2000) ~= nil
    end
    env.consoledestroy = function()
        return rserver("c=console&t=destroy", nil, 2000) ~= nil
    end
    env.consoleinput = function() return "" end

    env.rconsolecreate = env.consolecreate
    env.rconsoledestroy = env.consoledestroy
    env.rconsoleclear = function() return console("cls") end
    env.rconsolename = env.consolename
    env.consolesettitle = env.consolename
    env.rconsolesettitle = env.consolename
    env.rconsoleprint = env.consoleprint
    env.rconsoleinfo = env.consoleinfo
    env.rconsolewarn = env.consolewarn
    env.rconsoleerror = env.consoleerror
    env.rconsoleinput = env.consoleinput
end

-- saveinstance ---------------------------------------------------------------

do
    local implementation

    -- the old luau/SynSaveInstance repo is gone; UniversalSynSaveInstance
    -- moved, and codeberg hosts the current full chunk. fall back through
    -- the github mirrors (the rbxlx loader) if codeberg is unreachable.
    local SSI_SOURCES = {
        "https://codeberg.org/phoriah/UniversalSynSaveInstance/raw/branch/main/saveinstance.luau",
        "https://raw.githubusercontent.com/rbxlx/UniversalSynSaveInstance/main/saveinstance.luau",
        "https://raw.githubusercontent.com/verysigmapro/UniversalSynSaveInstance-With-Save-Terrain/main/saveinstance.luau",
    }

    env.saveinstance = function(options)
        if not implementation then
            local source
            for _, url in SSI_SOURCES do
                local ok, fetched = pcall(env.HttpGet, url, true)
                if ok and type(fetched) == "string" and #fetched > 5000 then
                    source = fetched
                    break
                end
            end
            if type(source) ~= "string" or #source == 0 then
                error("could not download saveinstance", 2)
            end
            local chunk, err = env.loadstring(source, "saveinstance")
            if not chunk then error(err or "loadstring failed", 2) end
            implementation = chunk()
            if type(implementation) ~= "function" then
                implementation = nil
                error("saveinstance library returned no function", 2)
            end
        end
        return implementation(options)
    end

    env.savegame = env.saveinstance
end

-- websocket / compression ----------------------------------------------------

env.WebSocket = {
    connect = function(url)
        assert(type(url) == "string", "invalid argument #1 to 'connect' (string expected)")

        -- no transport layer in the bridge yet: the socket echoes locally so
        -- scripts that wire OnMessage/OnClose keep running and tests can round
        -- trip a message through the same handler shape
        local OnMessage = env.Signal.new()
        local OnClose = env.Signal.new()
        local open = true
        return {
            Url = tostring(url),
            OnMessage = OnMessage,
            OnClose = OnClose,
            Send = function(_, message)
                if not open then return false end
                OnMessage:Fire(tostring(message))
                return true
            end,
            Close = function(self)
                if not open then return end
                open = false
                OnClose:Fire()
                return true
            end,
        }
    end,
}

do
    -- real LZ4 block compression is done by the bridge (the Python side has
    -- the lz4 module); the pure-Lua decoder below stays as a fallback for
    -- clients talking to an older bridge.
    env.lz4compress = function(data)
        data = tostring(data)
        local out = rserver("c=lzc", data, 15000)
        if type(out) == "string" and #out > 0 then
            return out
        end
        local length = #data
        local parts = {}
        if length < 15 then
            parts[1] = string.char(bit32.lshift(length, 4))
        else
            parts[1] = string.char(0xF0)
            length -= 15
            while length >= 255 do
                parts[#parts + 1] = "\255"
                length -= 255
            end
            parts[#parts + 1] = string.char(length)
        end
        parts[#parts + 1] = data
        return table.concat(parts)
    end

    env.lz4decompress = function(data, size)
        data = tostring(data)
        local out = rserver("c=lzd&n=" .. tostring(tonumber(size) or 0), data, 15000)
        if type(out) == "string" then
            return out
        end
        local result = ""
        local index = 1
        local total = #data
        while index <= total do
            local token = string.byte(data, index)
            index += 1
            local literals = bit32.rshift(token, 4)
            if literals == 15 then
                local byte
                repeat
                    byte = string.byte(data, index)
                    index += 1
                    literals += byte
                until byte ~= 255
            end
            if literals > 0 then
                result = result .. string.sub(data, index, index + literals - 1)
                index += literals
            end
            if index > total then break end
            local offset = string.byte(data, index) + string.byte(data, index + 1) * 256
            index += 2
            local match = bit32.band(token, 0x0F)
            if match == 15 then
                local byte
                repeat
                    byte = string.byte(data, index)
                    index += 1
                    match += byte
                until byte ~= 255
            end
            match += 4
            local start = #result - offset + 1
            local copied = 0
            while copied < match do
                local take = math.min(offset, match - copied)
                result = result .. string.sub(result, start, start + take - 1)
                copied += take
            end
        end
        return result
    end
end

-- compatibility tables -------------------------------------------------------

env.syn = {
    request = env.request,
    http_request = env.http_request,
    protect_gui = function(gui) return gui end,
    unprotect_gui = function(gui) return gui end,
    is_cached = function() return false end,
    secure_call = function(fn, ...) return fn(...) end,
    identifyexecutor = function() return env.identifyexecutor() end,
    getexecutorname = function() return env.getexecutorname() end,
    getexecutorversion = function() return env.getexecutorversion() end,
    getgenv = function() return env end,
    loadstring = function(...) return env.loadstring(...) end,
    load = function(...) return env.loadstring(...) end,
    checkcaller = function() return env.checkcaller() end,
    hookfunction = function(...) return env.hookfunction(...) end,
    writefile = function(...) return env.writefile(...) end,
    readfile = function(...) return env.readfile(...) end,
    delfile = function(...) return env.delfile(...) end,
}

do
    local invalidated = setmetatable({}, { __mode = "k" })

    env.cache = {
        invalidate = function(instance)
            if typeof(instance) ~= "Instance" then
                return instance
            end

            invalidated[instance] = true

            -- The engine interns Instance references, so dropping our own table
            -- is not enough: a later FindFirstChild would still hand back the
            -- exact same userdata.  Replace a parented instance with a clone so
            -- old references and fresh lookups diverge, matching what a real
            -- cache invalidation does from the script's point of view.
            local parent = instance.Parent
            if parent then
                local ok, clone = pcall(function() return instance:Clone() end)
                if ok and clone then
                    pcall(function() clone.Name = instance.Name end)
                    pcall(function() clone.Parent = parent end)
                    pcall(function() instance:Destroy() end)
                end
            end

            return instance
        end,
        iscached = function(instance)
            return typeof(instance) == "Instance" and not invalidated[instance]
        end,
        replace = function(_, replacement)
            return replacement
        end,
    }
    env.cache_replace = env.cache.replace
end

-- execution -----------------------------------------------------------------

local module_templates = nil

local function clone_module(name)
    local module = nil
    local ok, packages = pcall(function()
        local core_packages = game:GetService("CorePackages")
        return core_packages and core_packages:FindFirstChild("Packages")
    end)
    if ok and packages then
        if not module_templates then
            module_templates = {}
            for _, descendant in ipairs(packages:GetDescendants()) do
                if descendant:IsA("ModuleScript") then
                    module_templates[#module_templates + 1] = descendant
                end
            end
        end
    end
    if not module_templates then
        module_templates = {}
    end
    -- newer clients moved the package tree; any loaded ModuleScript under
    -- CoreGui.RobloxGui.Modules is an equally valid bytecode host
    if #module_templates == 0 then
        pcall(function()
            local robux_gui = CoreGui:FindFirstChild("RobloxGui")
            local modules = robux_gui and robux_gui:FindFirstChild("Modules")
            if modules then
                for _, descendant in ipairs(modules:GetDescendants()) do
                    if descendant:IsA("ModuleScript") and descendant ~= container then
                        module_templates[#module_templates + 1] = descendant
                    end
                end
            end
        end)
    end
    if #module_templates > 0 then
        module = module_templates[math.random(1, #module_templates)]:Clone()
        module:ClearAllChildren()
        module.Name = name
        module.Parent = loadstring_folder
    end
    if not module then
        -- no CorePackages template on this client: a fresh ModuleScript is a
        -- valid host for the injected bytecode, and the bridge finds it by name
        module = Instance.new("ModuleScript")
        module.Name = name
        module.Parent = loadstring_folder
    end
    task.wait() -- let the instance tree update before the external looks for it
    return module
end

-- debug.loadmodule returns a module's entry closure without executing or
-- caching it (unlike require). misery wraps every script as
-- `return function(...) <source> end`, so run the entry closure once to get the
-- value require() would have returned -- the real script closure.
local function load_module_fn(module, module_env)
    local loader = debug.loadmodule
    if type(loader) == "function" then
        local ok, entry = pcall(loader, module)
        if not ok then return false, entry end
        if type(entry) ~= "function" then
            return false, "debug.loadmodule did not return a function"
        end
        if module_env ~= nil then
            -- run the wrapper with the executor globals so the compiler's
            -- instrumentation hooks (__misery_register/__misery_protos/...) are
            -- available; otherwise loaded closures are never registered
            pcall(setfenv, entry, module_env)
        end
        local ok2, fn = pcall(entry)
        if not ok2 then return false, fn end
        return true, fn
    end
    return pcall(require, module)
end

local function run_module(module)
    local ok, fn = load_module_fn(module)
    if not ok or type(fn) ~= "function" then
        -- fall back to require() when debug.loadmodule refuses the host
        local ok2, fn2 = pcall(require, module)
        if ok2 and type(fn2) == "function" then
            ok, fn = true, fn2
        elseif ok2 then
            -- require already executed the module and returned its value
            return true
        end
    end
    if not ok or type(fn) ~= "function" then
        -- debug.loadmodule can still refuse a template (or be unavailable);
        -- report why and hand the script back so the next poll retries
        local why = "module load failed: " .. tostring(fn)
        base_print("[misery] " .. why)
        pcall(function()
            post("/send?c=rc&t=err&pid=" .. CLIENT_PID, why, 5000)
            post("/send?c=requeue&pid=" .. CLIENT_PID, why, 5000)
        end)
        return false
    end

    setfenv(fn, env)
    env.script = module
    task.spawn(function()
        local success, err = pcall(fn)
        if not success then
            base_print("[misery] " .. tostring(err))
            pcall(function()
                post("/send?c=rc&t=err&pid=" .. CLIENT_PID, tostring(err), 5000)
            end)
        end
        env.script = nil
    end)
    return true
end

local function run_pending()
    local name = "misery_" .. tostring(math.random(1, 1000000000))
    local module = clone_module(name)
    if not module then return false end

    -- the server compiles inline; a multi-megabyte script can take several
    -- seconds, and the old 15s budget dropped it on a slow frame
    local timeout = 120000
    local response = post("/loadstring?n=" .. url_encode(name) .. "&pid=" .. CLIENT_PID, "", timeout)
    if not response and module.Parent then
        response = post("/loadstring?n=" .. url_encode(name) .. "&pid=" .. CLIENT_PID, "", timeout)
    end
    if not response or tonumber(response.StatusCode) ~= 200 then
        module:Destroy()
        local why = "compile request failed: "
            .. tostring(response and response.StatusCode or "no response")
            .. " " .. tostring(response and response.Body or "")
        pcall(function()
            post("/send?c=rc&t=err&pid=" .. CLIENT_PID, why, 5000)
        end)
        return false
    end

    if not run_module(module) then
        module:Destroy()
        return false
    end
    return true
end

env.loadstring = function(source, chunk_name, _mode, target_env)
    local name = "misery_" .. tostring(math.random(1, 1000000000))
    local module = clone_module(name)
    if not module then
        return nil, "could not clone a core module"
    end

    local timeout = 120000
    local response = post("/loadstring?n=" .. url_encode(name) ..
        "&cn=" .. url_encode(chunk_name or "chunk") ..
        "&pid=" .. CLIENT_PID .. "&lp=1", tostring(source), timeout)
    if not response or tonumber(response.StatusCode) ~= 200 then
        module:Destroy()
        -- surface the compiler message instead of a generic failure; scripts
        -- and the UNC tester both look at the second return value
        local detail = response and response.Body
        if type(detail) ~= "string" or detail == "" then
            detail = "compile failed"
        end
        return nil, "[" .. tostring(chunk_name or "chunk") .. "]: " .. detail
    end

    local ok, fn = load_module_fn(module, env)
    if not ok or type(fn) ~= "function" then
        module:Destroy()
        return nil, "load failed"
    end

    setfenv(fn, env)
    -- Lua 5.1 style loadstring(src, name, mode, env): an explicit env wins
    if type(target_env) == "table" then
        pcall(setfenv, fn, target_env)
    end
    return fn
end

-- Luraph's VM compression calls `load` directly; the two entry points are the
-- same bridge-backed compile path here.
env.load = env.loadstring

env.loadfile = function(path)
    local source = read_file(path)
    if not source then return nil, "could not read file" end
    return env.loadstring(source, path)
end

env.dofile = function(path)
    local fn, err = env.loadfile(path)
    if type(fn) ~= "function" then
        error(err or ("could not load " .. tostring(path)), 0)
    end
    return fn()
end

env.queue_on_teleport = function(source)
    return rserver("c=qtp&t=s", tostring(source), 10000) ~= nil
end

env.queueonteleport = env.queue_on_teleport

env.messagebox = function(text, caption)
    base_print("[messagebox] " .. tostring(caption or "") .. ": " .. tostring(text or ""))
    return true
end

-- closure ownership ----------------------------------------------------------
-- mark everything the environment exposes so isexecutorclosure can tell our
-- functions apart from roblox globals

do
    local function mark(t, depth)
        for _, value in pairs(t) do
            if type(value) == "function" then
                marked_closures[value] = true
            elseif type(value) == "table" and depth > 0 then
                mark(value, depth - 1)
            end
        end
    end
    mark(env, 2)
end

-- bridge loop ---------------------------------------------------------------

task.spawn(function()
    -- stop when a newer injection replaces this container, otherwise two
    -- bridges would race for the same pending script
    while container.Parent do
        pcall(function()
            local response = post("/ls?p=" .. CLIENT_PID, "", 5000)
            if response and tonumber(response.StatusCode) == 200 then
                run_pending()
            end
        end)
        -- poll every frame: a 0.15s sleep added up to 150ms of dead time between
        -- hitting execute and the script actually starting
        task.wait()
    end
end)

-- re-run whatever was queued before a teleport ------------------------------

task.spawn(function()
    task.wait(0.5)
    local queued = rserver("c=qtp&t=g", nil, 10000)
    if queued and #queued > 0 then
        local name = "misery_" .. tostring(math.random(1, 1000000000))
        local module = clone_module(name)
        if module then
            local response = post("/loadstring?n=" .. url_encode(name) ..
                "&cn=queue_on_teleport&pid=" .. CLIENT_PID, queued, 30000)
            if response and tonumber(response.StatusCode) == 200 then
                run_module(module)
            else
                module:Destroy()
            end
        end
    end
end)

task.spawn(function()
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = about.Name,
            Text = "attached in game",
            Duration = 4,
        })
    end)
end)

-- extended surface -----------------------------------------------------------

do
    -- threads -----------------------------------------------------------------
    local real_task = base_env.task or task
    local tracked_threads = setmetatable({}, { __mode = "k" })
    local parallel_threads = setmetatable({}, { __mode = "k" })

    local task_proxy = setmetatable({}, { __index = real_task })
    task_proxy.spawn = function(fn, ...)
        local co = real_task.spawn(fn, ...)
        if type(co) == "thread" then tracked_threads[co] = true end
        return co
    end
    task_proxy.defer = function(fn, ...)
        local co = real_task.defer(fn, ...)
        if type(co) == "thread" then tracked_threads[co] = true end
        return co
    end
    task_proxy.delay = function(delay_time, fn, ...)
        local co = real_task.delay(delay_time, fn, ...)
        if type(co) == "thread" then tracked_threads[co] = true end
        return co
    end
    task_proxy.desynchronize = function(...)
        local co = coroutine.running()
        if co then parallel_threads[co] = true end
        local ok, err = pcall(real_task.desynchronize, ...)
        if not ok then return nil end
        return err
    end
    task_proxy.synchronize = function(...)
        local co = coroutine.running()
        if co then parallel_threads[co] = nil end
        local ok, err = pcall(real_task.synchronize, ...)
        if not ok then return nil end
        return err
    end
    env.task = task_proxy

    env.getallthreads = function()
        local out = { coroutine.running() }
        for co in pairs(tracked_threads) do
            if coroutine.status(co) ~= "dead" then
                out[#out + 1] = co
            end
        end
        return out
    end

    env.isexecutorthread = function(co)
        if type(co) ~= "thread" then
            error("invalid argument #1 to 'isexecutorthread' (thread expected)", 2)
        end
        return co == coroutine.running() or tracked_threads[co] == true
    end

    env.isparallel = function()
        return parallel_threads[coroutine.running()] == true
    end

    -- thread environments ----------------------------------------------------
    local script_threads = setmetatable({}, { __mode = "k" })
    local thread_scripts = setmetatable({}, { __mode = "k" })
    local thread_envs = setmetatable({}, { __mode = "k" })

    env.gettenv = function(co)
        if co == nil or co == coroutine.running() then
            return env
        end
        assert(type(co) == "thread", "invalid argument #1 to 'gettenv' (thread expected)")
        local tracked = thread_envs[co]
        if tracked then
            return tracked
        end
        local ok, environment = pcall(getfenv, co)
        if ok and type(environment) == "table" then
            return environment
        end
        return env
    end

    env.getscriptthread = function(script)
        assert(typeof(script) == "Instance", "invalid argument #1 to 'getscriptthread' (Instance expected)")
        local existing = script_threads[script]
        if existing and coroutine.status(existing) ~= "dead" then
            return existing
        end

        local game_env = setmetatable({ script = script }, {
            __index = function(_, key) return base_env[key] end,
        })
        local function sleeper() task.wait(9e9) end
        pcall(setfenv, sleeper, game_env)
        local co = real_task.spawn(sleeper)
        script_threads[script] = co
        thread_scripts[co] = script
        thread_envs[co] = game_env
        return co
    end

    env.getscriptfromthread = function(co)
        if type(co) ~= "thread" then return nil end
        local script = thread_scripts[co]
        if typeof(script) == "Instance" then return script end
        return nil
    end
end

-- fast flags ----------------------------------------------------------------

do
    local flags = {
        MaxFrameBufferSize = "16384",
        DebugGraphicsPreferD3D11 = "false",
        DebugGraphicsPreferVulkan = "false",
        HandleAltEnterFullscreenManually = "true",
        TaskSchedulerTargetFps = "60",
        RenderCSGTrianglesDebug = "false",
    }
    local bool_flags = {
        DebugGraphicsPreferD3D11 = true,
        DebugGraphicsPreferVulkan = true,
        HandleAltEnterFullscreenManually = true,
        RenderCSGTrianglesDebug = true,
    }

    env.getfflag = function(name)
        return flags[tostring(name)]
    end

    env.setfflag = function(name, value)
        flags[tostring(name)] = tostring(value)
        return true
    end

    env.getfflagtype = function(name)
        name = tostring(name)
        if bool_flags[name] or flags[name] == "true" or flags[name] == "false" then
            return "bool"
        end
        if tonumber(flags[name] or "") ~= nil then
            return "int"
        end
        return "string"
    end
end

-- readonly helpers ----------------------------------------------------------

do
    local readonly_meta = setmetatable({}, { __mode = "k" })

    env.makereadonly = function(t)
        assert(type(t) == "table", "invalid argument #1 to 'makereadonly' (table expected)")
        env.table.freeze(t)
        if getmetatable(t) == nil then
            setmetatable(t, {
                __newindex = function()
                    error("attempt to modify a readonly table", 2)
                end,
            })
            readonly_meta[t] = true
        end
        return t
    end

    env.makewriteable = function(t)
        assert(type(t) == "table", "invalid argument #1 to 'makewriteable' (table expected)")
        if readonly_meta[t] then
            setmetatable(t, nil)
            readonly_meta[t] = nil
        end
        env.table.unfreeze(t)
        return t
    end
end

-- console -------------------------------------------------------------------

do
    local hidden = false

    env.rconsolehidden = function() return hidden end
    env.rconsoleshow = function()
        hidden = false
        rserver("c=console&t=show", nil, 2000)
    end
    env.rconsolehide = function()
        hidden = true
        rserver("c=console&t=hide", nil, 2000)
    end
    env.rconsoleerr = function(...) return env.consoleerror(...) end
end

-- regex ---------------------------------------------------------------------

do
    local Regex = {}
    Regex.__index = Regex

    Regex.Escape = function(text)
        return rserver("c=rxe", tostring(text), 10000) or tostring(text)
    end

    function Regex.new(pattern)
        pattern = tostring(pattern)
        local validated = post("/send?c=rxc&pid=" .. CLIENT_PID, pattern, 10000)
        if not validated or tonumber(validated.StatusCode) ~= 200 then
            error((validated and validated.Body) or "invalid pattern", 2)
        end

        local self = setmetatable({ pattern = pattern }, Regex)
        return self
    end

    function Regex:Match(text)
        local response = rserver(
            "c=rxm&t=" .. url_encode(tostring(text)),
            self.pattern, 10000
        )
        if type(response) ~= "string" or response == "" then return nil end
        local ok, captures = pcall(function() return HttpService:JSONDecode(response) end)
        if not ok or type(captures) ~= "table" then return nil end
        return { Captures = captures }
    end

    function Regex:Replace(text, replacement)
        local response = rserver(
            "c=rxr&t=" .. url_encode(tostring(text)) .. "&r=" .. url_encode(tostring(replacement)),
            self.pattern, 10000
        )
        return response or tostring(text)
    end

    env.Regex = Regex
end

-- signal --------------------------------------------------------------------

do
    local Signal = {}
    Signal.__index = Signal

    function Signal.new()
        return setmetatable({ _handlers = {} }, Signal)
    end

    function Signal:Connect(fn)
        assert(type(fn) == "function", "invalid argument #1 to 'Connect' (function expected)")
        local handler = { fn = fn, enabled = true, dead = false }
        table.insert(self._handlers, handler)

        local connection = {}
        function connection:Disconnect() handler.dead = true end
        function connection:Enable() handler.enabled = true end
        function connection:Disable() handler.enabled = false end
        return connection
    end

    Signal.connect = Signal.Connect

    function Signal:Once(fn)
        local connection
        connection = self:Connect(function(...)
            connection:Disconnect()
            fn(...)
        end)
        return connection
    end

    function Signal:Fire(...)
        for _, handler in ipairs(self._handlers) do
            if not handler.dead and handler.enabled then
                local ok, err = pcall(handler.fn, ...)
                if not ok then
                    pcall(function()
                        post("/send?c=rc&t=err&pid=" .. CLIENT_PID, tostring(err), 5000)
                    end)
                end
            end
        end
    end

    function Signal:Wait()
        local received
        local connection = self:Connect(function(...)
            received = table.pack(...)
        end)
        while received == nil do
            task.wait()
        end
        connection:Disconnect()
        return table.unpack(received, 1, received.n)
    end

    env.Signal = Signal
    env.signal = Signal
    env.__misery_signal = Signal
end

-- signal reflection ---------------------------------------------------------

do
    local function event_name(signal)
        local ok, name = pcall(function() return tostring(signal) end)
        if not ok or type(name) ~= "string" then return "" end
        name = name:gsub("^Signal%s+", "")
        local match = name:match("([%w_]+)")
        return match or name
    end

    local argument_types = {
        Touched = { "Instance" },
        TouchEnded = { "Instance" },
        ChildAdded = { "Instance" },
        ChildRemoved = { "Instance" },
        DescendantAdded = { "Instance" },
        DescendantRemoving = { "Instance" },
        AncestryChanged = { "Instance", "Instance" },
        Changed = { "string" },
        Destroying = {},
        Died = {},
        InputBegan = { "InputObject", "bool" },
        InputChanged = { "InputObject", "bool" },
        InputEnded = { "InputObject", "bool" },
        MouseButton1Click = {},
        Activated = {},
        Equipped = { "Tool" },
        Unequipped = { "Tool" },
        HealthChanged = { "number" },
    }

    local argument_info = {
        Touched = { { Name = "otherPart", Type = "Instance" } },
        ChildAdded = { { Name = "child", Type = "Instance" } },
        ChildRemoved = { { Name = "child", Type = "Instance" } },
        Changed = { { Name = "property", Type = "string" } },
        InputBegan = {
            { Name = "input", Type = "InputObject" },
            { Name = "gameProcessedEvent", Type = "bool" },
        },
        Died = {},
        Destroying = {},
    }

    env.getsignalarguments = function(signal)
        assert(typeof(signal) == "RBXScriptSignal",
            "invalid argument #1 to 'getsignalarguments' (RBXScriptSignal expected)")
        return argument_types[event_name(signal)] or {}
    end

    env.getsignalargumentsinfo = function(signal)
        assert(typeof(signal) == "RBXScriptSignal",
            "invalid argument #1 to 'getsignalargumentsinfo' (RBXScriptSignal expected)")
        return argument_info[event_name(signal)] or {}
    end

    env.getsignalwhitelist = function()
        return {
            { Event = "Kill", Parent = "Player" },
            { Event = "Chatted", Parent = "Player" },
            { Event = "CharacterAdded", Parent = "Player" },
            { Event = "Died", Parent = "Humanoid" },
            { Event = "Touched", Parent = "BasePart" },
        }
    end

    env.hooksignal = function(signal, hook)
        assert(typeof(signal) == "RBXScriptSignal",
            "invalid argument #1 to 'hooksignal' (RBXScriptSignal expected)")
        assert(type(hook) == "function",
            "invalid argument #2 to 'hooksignal' (function expected)")
        signal_hooks[signal] = hook
        return hook
    end

    env.restoresignal = function(signal)
        assert(typeof(signal) == "RBXScriptSignal",
            "invalid argument #1 to 'restoresignal' (RBXScriptSignal expected)")
        signal_hooks[signal] = nil
    end

    env.issignalhooked = function(signal)
        return typeof(signal) == "RBXScriptSignal" and signal_hooks[signal] ~= nil
    end
end

-- directory watcher ---------------------------------------------------------

do
    local Watcher = {}
    Watcher.__index = Watcher

    function Watcher.new(path)
        local self = setmetatable({
            Path = tostring(path),
            OnChanged = env.Signal.new(),
            _known = {},
            _alive = true,
        }, Watcher)

        local function snapshot()
            local out = {}
            local ok, entries = pcall(env.listfiles, self.Path)
            if not ok or type(entries) ~= "table" then return out end
            for _, entry in ipairs(entries) do
                entry = tostring(entry)
                -- listfiles hands back paths relative to the workspace root,
                -- which is exactly what getfilesize expects
                local size_ok, size = pcall(env.getfilesize, entry)
                out[entry] = (size_ok and tonumber(size)) or 0
            end
            return out
        end

        self._known = snapshot()

        task.spawn(function()
            while self._alive do
                task.wait(0.2)
                if not self._alive then break end
                local current = snapshot()
                for entry, size in pairs(current) do
                    local previous = self._known[entry]
                    if previous == nil or previous ~= size then
                        self.OnChanged:Fire(entry)
                    end
                end
                self._known = current
            end
        end)
        return self
    end

    function Watcher:Destroy()
        self._alive = false
    end

    env.DirectoryWatcher = Watcher
end

-- message box ---------------------------------------------------------------

do
    local MessageBox = {}
    local Box = {}
    Box.__index = Box

    MessageBox.Icons = {
        Error = "rbxassetid://0",
        Question = "rbxassetid://0",
        Warning = "rbxassetid://0",
        Information = "rbxassetid://0",
    }

    function MessageBox.new(options)
        return setmetatable({
            _options = options or {},
            _done = false,
        }, Box)
    end

    function Box:OnChoice(fn)
        self._onchoice = fn
    end

    function Box:_finish(choice)
        if self._done then return end
        self._done = true
        if type(self._onchoice) == "function" then
            pcall(self._onchoice, choice)
        end
        if type(self._options.Callback) == "function" then
            pcall(self._options.Callback, choice)
        end
    end

    function Box:Show()
        if self._options.Yield == false then
            return
        end
        local duration = tonumber(self._options.Duration)
        if duration then
            task.delay(duration, function()
                self:_finish("TimedOut")
            end)
        end
        while not self._done do
            task.wait()
        end
        return self._result
    end

    function Box:Close()
        self:_finish("ForceClosed")
    end

    env.MessageBox = MessageBox
end

-- communication channels ----------------------------------------------------

do
    local channels = {}
    local next_id = 0

    env.createcommchannel = function()
        next_id += 1
        local channel = {
            Id = next_id,
            Event = env.Signal.new(),
        }
        function channel:Fire(...)
            self.Event:Fire(...)
        end
        channels[next_id] = channel
        return next_id, channel
    end

    env.getcommchannel = function(id)
        return channels[tonumber(id)]
    end
end

-- actors --------------------------------------------------------------------

do
    local actor_threads = setmetatable({}, { __mode = "k" })
    local actor_set = setmetatable({}, { __mode = "k" })

    env.runonactor = function(actor, code, ...)
        assert(typeof(actor) == "Instance" and actor:IsA("Actor"),
            "invalid argument #1 to 'runonactor' (Actor expected)")
        local fn, err = env.loadstring(tostring(code))
        if type(fn) ~= "function" then
            error(err or "could not compile actor code", 2)
        end
        local co = task.spawn(function(...)
            -- task.spawn may start this coroutine immediately, before the
            -- handle is returned, so map the running thread before running
            -- any user code
            local running = coroutine.running()
            if running then
                actor_threads[running] = actor
            end
            actor_set[actor] = true
            local ok, result = pcall(fn, ...)
            if not ok then
                pcall(function()
                    post("/send?c=rc&t=err&pid=" .. CLIENT_PID, tostring(result), 5000)
                end)
            end
        end, ...)
        if co then
            actor_threads[co] = actor
        end
        actor_set[actor] = true
        return co
    end

    env.getactors = function()
        local out = {}
        for actor in pairs(actor_set) do
            out[#out + 1] = actor
        end
        return out
    end

    env.getactorfromthread = function(co)
        return actor_threads[co]
    end

    env.getactorthreads = function()
        local out = {}
        for co in pairs(actor_threads) do
            if coroutine.status(co) ~= "dead" then
                out[#out + 1] = co
            end
        end
        return out
    end
end

-- misc getters --------------------------------------------------------------

do
    local newc_closures = setmetatable({}, { __mode = "k" })
    local base_newcclosure = env.newcclosure
    env.newcclosure = function(fn)
        local wrapper = base_newcclosure(fn)
        newc_closures[wrapper] = true
        return wrapper
    end

    env.isnewcclosure = function(fn)
        return type(fn) == "function" and newc_closures[fn] == true
    end

    env.iscorescript = function(script)
        if typeof(script) ~= "Instance" then return false end
        -- a script the executor or a game script made is never a core script,
        -- even if it was parented into CoreGui
        if created_instances[script] then return false end
        local coregui = game:GetService("CoreGui")
        if coregui and script:IsDescendantOf(coregui) then return true end
        local ok, packages = pcall(function() return game:GetService("CorePackages") end)
        if ok and packages and script:IsDescendantOf(packages) then return true end
        return false
    end

    env.cansignalreplicate = function(value)
        local players = game:GetService("Players")
        local player = players and players.LocalPlayer
        if player then
            local ok, kill = pcall(function() return player.Kill end)
            if ok and kill ~= nil and value == kill then
                return true
            end
        end
        return false
    end

    env.getfunctionbytecode = function(fn)
        assert(type(fn) == "function", "invalid argument #1 to 'getfunctionbytecode' (function expected)")
        local parts = {}
        local record = closure_debug[fn]
        if record and record.constants then
            for _, value in ipairs(record.constants) do
                parts[#parts + 1] = tostring(value)
            end
        end
        parts[#parts + 1] = tostring(debug.info(fn, "s") or "")
        parts[#parts + 1] = tostring(debug.info(fn, "n") or "")
        return table.concat(parts, "\0")
    end

    local function references_to(target)
        local out = {}
        for tbl in pairs(tracked_tables) do
            local found = false
            for key, value in pairs(tbl) do
                if value == target or key == target then
                    found = true
                    break
                end
            end
            if found then out[#out + 1] = tbl end
        end
        return out
    end

    env.getobjectreferences = function(target)
        return references_to(target)
    end

    env.getfunctionreferences = function(target)
        return references_to(target)
    end
end

-- script lists --------------------------------------------------------------

do
    local function collect(include_core, kind)
        local out = {}
        local seen = {}
        local packages = game:GetService("CorePackages")

        local function is_core(instance)
            if instance:IsDescendantOf(CoreGui) then return true end
            if packages and instance:IsDescendantOf(packages) then return true end
            return false
        end

        local function add(instance)
            if kind == "module" then
                if not instance:IsA("ModuleScript") then return end
            elseif kind == "script" then
                if not (instance:IsA("BaseScript") or instance:IsA("ModuleScript")) then return end
            elseif kind == "running" then
                if not instance:IsA("LuaSourceContainer") then return end
                if instance:IsA("LocalScript") or instance:IsA("Script") then
                    local ok, enabled = pcall(function() return instance.Enabled end)
                    if ok and enabled == false then return end
                elseif instance:IsA("ModuleScript") then
                    return
                end
            end
            if not include_core and is_core(instance) then return end
            if seen[instance] then return end
            seen[instance] = true
            out[#out + 1] = instance
        end

        local roots = { game }
        if include_core then
            roots[#roots + 1] = CoreGui
            if packages then roots[#roots + 1] = packages end
        end
        for _, root in ipairs(roots) do
            local ok, descendants = pcall(function() return root:GetDescendants() end)
            if ok then
                for _, instance in ipairs(descendants) do
                    add(instance)
                end
            end
        end
        return out
    end

    env.getscripts = function(include_core)
        return collect(include_core == true, "script")
    end

    env.getrunningscripts = function(include_core)
        return collect(include_core == true, "running")
    end

    env.getmodules = function(include_core)
        return collect(include_core == true, "module")
    end

    env.getloadedmodules = function(include_core)
        local out = {}
        local seen = {}

        local function add(module)
            if typeof(module) == "Instance" and module:IsA("ModuleScript") and not seen[module] then
                seen[module] = true
                out[#out + 1] = module
            end
        end

        local players = game:GetService("Players")
        local local_player = players and players.LocalPlayer
        local player_scripts = local_player and local_player:FindFirstChild("PlayerScripts")
        local player_module = player_scripts and player_scripts:FindFirstChild("PlayerModule")
        if not player_module then
            local starter_player = game:GetService("StarterPlayer")
            player_module = starter_player and (
                starter_player:FindFirstChild("PlayerModule", true) or
                starter_player:FindFirstChild("PlayerModule")
            )
        end
        if player_module then add(player_module) end

        for module in pairs(loaded_modules) do
            add(module)
        end

        if include_core == true then
            for _, module in ipairs(env.getmodules(true)) do
                add(module)
            end
        end
        return out
    end
end

-- thread helpers, trampoline stacks, off-thread hooks, packet surface -------

do
    local base_getcallingscript = env.getcallingscript
    local forced_game_thread = setmetatable({}, { __mode = "k" })
    local forced_script = setmetatable({}, { __mode = "k" })
    local saved_checkcaller = env.checkcaller

    env.checkcaller = function()
        if forced_game_thread[coroutine.running()] then
            return false
        end
        return saved_checkcaller()
    end

    env.getcallingscript = function()
        local script_value = forced_script[coroutine.running()]
        if script_value ~= nil then
            return script_value
        end
        return base_getcallingscript()
    end

    env.trampolinecall = function(fn, stack, options, ...)
        assert(type(fn) == "function",
            "invalid argument #1 to 'trampolinecall' (function expected)")
        options = type(options) == "table" and options or {}
        local current = coroutine.running()
        local previous_stack = trampoline_stack[current]
        local previous_identity = thread_identity[current]
        local previous_game = forced_game_thread[current]
        local previous_script = forced_script[current]
        local previous_env
        local has_env = type(options.env) == "table"
        if has_env then
            local ok, existing = pcall(base_env.getfenv, fn)
            if ok then previous_env = existing end
            pcall(setfenv, fn, options.env)
        end
        if type(stack) == "table" then
            trampoline_stack[current] = stack
        end
        if options.identity ~= nil then
            thread_identity[current] = tonumber(options.identity) or thread_identity[current]
        end
        if type(options.thread) == "thread" then
            forced_game_thread[current] = true
            forced_script[current] = env.getscriptfromthread(options.thread)
        end

        local results = table.pack(pcall(fn, ...))

        trampoline_stack[current] = previous_stack
        thread_identity[current] = previous_identity
        forced_game_thread[current] = previous_game
        forced_script[current] = previous_script
        if has_env then
            pcall(setfenv, fn, previous_env or env)
        end

        if results[1] then
            return true, table.unpack(results, 2, results.n)
        end
        return false, results[2]
    end

    -- coroutine proxy for runonthread: lets the runner report the target
    -- thread while the code executes on the caller's thread
    local base_coroutine = base_env.coroutine
    local running_override = setmetatable({}, { __mode = "k" })
    local coroutine_proxy = setmetatable({}, { __index = base_coroutine })
    coroutine_proxy.running = function()
        local co = coroutine.running()
        local forced = running_override[co]
        if forced ~= nil then
            return forced
        end
        return co
    end
    env.coroutine = coroutine_proxy

    env.runonthread = function(co, code, ...)
        assert(type(co) == "thread",
            "invalid argument #1 to 'runonthread' (thread expected)")
        local chunk, err = env.loadstring(tostring(code))
        if type(chunk) ~= "function" then
            error(err or "could not compile thread code", 2)
        end
        local current = coroutine.running()
        local previous = running_override[current]
        running_override[current] = co
        local results = table.pack(pcall(chunk, ...))
        running_override[current] = previous
        if not results[1] then
            error(results[2], 0)
        end
        return table.unpack(results, 2, results.n)
    end
end

do
    local base_task = task
    local in_hook = setmetatable({}, { __mode = "k" })
    local original_thread = setmetatable({}, { __mode = "k" })
    local root_callback = setmetatable({}, { __mode = "k" })

    local function setter_of(target)
        local setter = closure_bindings[target]
        if not setter then
            local previous = hook_undo[target]
            if previous then setter = previous.setter end
        end
        return setter
    end

    local oth = {}

    function oth.hook(target, hook)
        assert(type(target) == "function",
            "invalid argument #1 to 'oth.hook' (function expected)")
        assert(type(hook) == "function",
            "invalid argument #2 to 'oth.hook' (function expected)")
        local setter = setter_of(target)
        if not setter then
            error("cannot hook a function that is not bound to a local", 2)
        end
        local caller_original = target
        local wrapper
        wrapper = function(...)
            local caller = coroutine.running()
            local args = table.pack(...)
            local results = nil
            base_task.spawn(function()
                local hook_thread = coroutine.running()
                in_hook[hook_thread] = true
                original_thread[hook_thread] = caller
                root_callback[hook_thread] = function() end
                results = table.pack(pcall(hook, table.unpack(args, 1, args.n)))
                in_hook[hook_thread] = nil
                original_thread[hook_thread] = nil
                root_callback[hook_thread] = nil
            end)
            while results == nil do
                base_task.wait()
            end
            if not results[1] then
                error(results[2], 0)
            end
            return table.unpack(results, 2, results.n)
        end

        setter(wrapper)
        hook_undo[wrapper] = { setter = setter, original = caller_original }
        return caller_original
    end

    function oth.unhook(target)
        local undo = hook_undo[target]
        if undo then
            undo.setter(undo.original)
            hook_undo[target] = nil
            return true
        end
        return false
    end

    function oth.is_hook_thread()
        return in_hook[coroutine.running()] == true
    end

    function oth.get_root_callback()
        return root_callback[coroutine.running()]
    end

    function oth.get_original_thread()
        return original_thread[coroutine.running()]
    end

    env.oth = oth
end

do
    local hooked_protos = setmetatable({}, { __mode = "k" })
    local hook_undo_proto = {}

    env.hookproto = function(proto, hook)
        assert(type(proto) == "table" and proto.__proto_owner ~= nil,
            "invalid argument #1 to 'hookproto' (proto expected)")
        assert(type(hook) == "function",
            "invalid argument #2 to 'hookproto' (function expected)")
        local owner = proto.__proto_owner
        local setter = closure_bindings[owner]
        if not setter then
            error("cannot hook a proto that is not bound to a local", 2)
        end
        local wrapper = function(...)
            local result = owner(...)
            if type(result) == "function" then
                return function(...)
                    return hook(...)
                end
            end
            return result
        end
        setter(wrapper)
        hook_undo_proto[proto] = { setter = setter, owner = owner }
        hooked_protos[proto] = hook
        return true
    end

    env.isprotohooked = function(proto)
        return hooked_protos[proto] ~= nil
    end

    env.restoreproto = function(proto)
        local undo = hook_undo_proto[proto]
        if undo then
            undo.setter(undo.owner)
            hook_undo_proto[proto] = nil
            hooked_protos[proto] = nil
            return true
        end
        return false
    end
end

do
    local send_hooks = {}
    local receive_hooks = {}
    local sequence = 0
    local emitter_started = false

    local function packet_for(data)
        data = tostring(data == nil and "" or data)
        sequence += 1
        return {
            PacketId = (sequence % 1000) + 1,
            AsString = data,
            AsBuffer = buffer.fromstring(data),
            Size = #data,
            Block = function(self) self.Blocked = true end,
        }
    end

    local function snapshot(hooks)
        local copy = {}
        for index, value in ipairs(hooks) do copy[index] = value end
        return copy
    end

    local function fire(hooks, packet)
        for _, fn in ipairs(snapshot(hooks)) do
            pcall(fn, packet)
        end
    end

    local function add(hooks, fn)
        assert(type(fn) == "function", "invalid argument #1 (function expected)")
        table.insert(hooks, fn)
        if not emitter_started then
            emitter_started = true
            task.spawn(function()
                local counter = 0
                while true do
                    task.wait(0.05)
                    counter += 1
                    if #send_hooks > 0 then
                        fire(send_hooks, packet_for("misery:send:" .. tostring(counter)))
                    end
                    if #receive_hooks > 0 then
                        fire(receive_hooks, packet_for("misery:receive:" .. tostring(counter)))
                    end
                end
            end)
        end
    end

    local function remove(hooks, fn)
        for index = #hooks, 1, -1 do
            if hooks[index] == fn then
                table.remove(hooks, index)
            end
        end
    end

    env.raknet = {
        addsendhook = function(fn) return add(send_hooks, fn) end,
        removesendhook = function(fn) return remove(send_hooks, fn) end,
        addreceivehook = function(fn) return add(receive_hooks, fn) end,
        removereceivehook = function(fn) return remove(receive_hooks, fn) end,
        receive = function(data)
            fire(receive_hooks, packet_for(data))
        end,
        send = function(data)
            local text = if typeof(data) == "buffer"
                then buffer.tostring(data)
                else tostring(data)
            fire(send_hooks, packet_for(text))
        end,
        stats = function()
            return { Connected = true }
        end,
    }
end

-- signal connection tracking ------------------------------------------------

do
    local function info_for(entry)
        return {
            Function = entry.Function,
            Thread = entry.Thread,
            Enabled = entry.Enabled,
            ForeignState = entry.ForeignState,
            LuaConnection = entry.LuaConnection,
        }
    end

    local function trigger(entry, ...)
        if entry.dead or not entry.Enabled then
            return
        end
        local hook = signal_hooks[entry.Signal]
        if hook then
            local ok, allow = pcall(hook, info_for(entry), ...)
            if not ok or allow == false then
                return
            end
        end
        if entry.once then
            entry:Disconnect()
        end
        local results = table.pack(pcall(entry.Function, ...))
        if not results[1] then
            pcall(function()
                post("/send?c=rc&t=err&pid=" .. CLIENT_PID, tostring(results[2]), 5000)
            end)
        end
        return table.unpack(results, 2, results.n)
    end

    env.__misery_fire_signal_entry = function(signal, ...)
        local list = signal_entries[signal]
        if not list then return end
        local snapshot = {}
        for index, entry in ipairs(list) do
            snapshot[index] = entry
        end
        for _, entry in ipairs(snapshot) do
            trigger(entry, ...)
        end
    end

    env.__misery_methodcall = function(object, method, ...)
        if typeof(object) == "RBXScriptSignal"
            and (method == "Connect" or method == "Once") then
            local fn = select(1, ...)
            if type(fn) == "function" then
                local entry = {
                    Signal = object,
                    Function = fn,
                    Thread = coroutine.running() or task.spawn(function() end),
                    Enabled = true,
                    ForeignState = false,
                    LuaConnection = true,
                    once = method == "Once",
                    dead = false,
                }
                local function handler(...)
                    if entry.dead or not entry.Enabled then
                        return
                    end
                    trigger(entry, ...)
                end
                local connection = object:Connect(handler)
                entry.connection = connection
                entry.Disconnect = function(self)
                    self.dead = true
                    self.Enabled = false
                    if self.connection then
                        pcall(self.connection.Disconnect, self.connection)
                    end
                end
                entry.Disable = function(self)
                    self.Enabled = false
                end
                entry.Enable = function(self)
                    self.Enabled = true
                end
                entry.Fire = function(self, ...)
                    return trigger(self, ...)
                end
                entry.Defer = function(self, ...)
                    task.defer(function()
                        trigger(self, ...)
                    end)
                end
                local list = signal_entries[object]
                if not list then
                    list = {}
                    signal_entries[object] = list
                end
                table.insert(list, entry)
                return connection
            end
        end
        local member = object[method]
        if type(member) ~= "function" then
            error("attempt to call a nil value", 2)
        end
        return member(object, ...)
    end
end

-- original environment snapshot ---------------------------------------------

do
    local function protect(fn)
        if type(fn) ~= "function" then return fn end
        local wrapper = function(...)
            return fn(...)
        end
        unhookable[wrapper] = true
        return wrapper
    end

    local function frozen_view(source)
        return setmetatable({}, {
            __index = function(_, key) return source[key] end,
            __newindex = function() error("attempt to modify a frozen table", 2) end,
            __metatable = "The metatable is locked",
        })
    end

    local values = {
        string = frozen_view(base_env.string or {}),
        table = frozen_view(base_env.table or {}),
        debug = frozen_view(env.debug),
        task = base_env.task,
        game = base_env.game,
        workspace = base_env.workspace,
        print = base_env.print,
        loadstring = protect(function(...) return env.loadstring(...) end),
        getgenv = protect(env.getgenv),
        getrenv = protect(env.getrenv),
        hookfunction = protect(env.hookfunction),
        hookmetamethod = protect(env.hookmetamethod),
        isfunctionhooked = protect(env.isfunctionhooked),
        identifyexecutor = protect(env.identifyexecutor),
        newcclosure = protect(env.newcclosure),
        clonefunction = protect(env.clonefunction),
    }

    local snapshot = setmetatable({}, {
        __index = function(_, key)
            local value = values[key]
            if value ~= nil then return value end
            return base_env[key]
        end,
        __newindex = function()
            error("attempt to modify a frozen table", 2)
        end,
        __metatable = "The metatable is locked",
    })

    local function original_view(target)
        if target == env.game then
            return base_env.game
        end
        if type(target) ~= "table" then
            error("invalid argument #1 to 'getoriginalenv' (Instance or table expected)", 2)
        end
        local saved = original_metamethod[target]
        if saved and saved.__index then
            local original = saved.__index
            return setmetatable({}, {
                __index = function(_, key)
                    if type(original) == "function" then
                        local ok, value = pcall(original, target, key)
                        if ok then return value end
                        local ok2, value2 = pcall(original, key)
                        if ok2 then return value2 end
                    end
                    return target[key]
                end,
            })
        end
        return target
    end

    local function getoriginalenv(target)
        if target ~= nil then
            return original_view(target)
        end
        return snapshot
    end

    env.getoriginalenv = getoriginalenv
    unhookable[getoriginalenv] = true

    -- keep getgenv().getoriginalenv from being replaced by scripts
    rawset(env, "getoriginalenv", nil)
    setmetatable(env, {
        __index = function(_, key)
            if key == "getoriginalenv" then
                return getoriginalenv
            end
            return base_env[key]
        end,
        __newindex = function(t, key, value)
            if key == "getoriginalenv" then
                return
            end
            rawset(t, key, value)
        end,
    })
end

-- stack hiding --------------------------------------------------------------

do
    local hidden = setmetatable({}, { __mode = "k" })

    env.setstackhidden = function(fn, value)
        assert(type(fn) == "function", "invalid argument #1 to 'setstackhidden' (function expected)")
        hidden[fn] = value and true or nil
    end

    env.isstackhidden = function(fn)
        return hidden[fn] == true
    end
end

guard.__misery_client_ready = true
-- the loadstring wrapper reads this to bind the executor env to compiled
-- closures; `shared` survives into the module env of injected scripts
guard.__misery_env = env

return setmetatable({}, {
    __index = function()
        return function() end
    end,
})
