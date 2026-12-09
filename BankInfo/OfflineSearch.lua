-- Owned parser adapted from BetterBags util/query.lua:10-350.
-- No native module, index, callbacks or runtime dependencies.
--[[
MIT License

Copyright (c) 2023 Antonio Lobato

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

]]
local _, ns = ...
local Search = {}; ns.OfflineSearch = Search
local QueryParser = {}
-- 1: AND and OR at one precedence, grouped left to right. 2: AND binds tighter than OR, as in Lua.
QueryParser.VERSION = 2

-- Node types: "logical" (AND, OR with left and right; NOT with expression), "comparison" (field op
-- value, both plain words: what the search has always read), "compare" (left op right, either an
-- expression), "term" (a word searched for everywhere), and the expressions: "word" (a word the
-- search resolves: a field, a player value, a number, money, or text), "arith" (+ - * / %), "neg"
-- (unary minus), "call" (a function).
---@class QueryNode
---@field type string
---@field value? string
---@field quoted? boolean The word was quoted: always text.
---@field left? QueryNode
---@field right? QueryNode
---@field operator? string
---@field field? string
---@field expression? QueryNode
---@field name? string A call's function.
---@field args? QueryNode[] A call's arguments.

-- FUNCTIONS are the functions a query can call; Vendor's math. spelling names the same.
QueryParser.FUNCTIONS = { min = true, max = true, floor = true, ceil = true, abs = true }

-- ARITH_SIGNS are words that are arithmetic operators when they stand alone; inside a word (100-10,
-- -5) they are part of it, as every query read them before arithmetic.
local ARITH_SIGNS = { ["+"] = true, ["-"] = true, ["*"] = true, ["/"] = true, ["%"] = true }

-- Lexer splits a query into tokens. Its second result is each token's span in the input:
-- { first character, last character }.
---@private
---@param input string
---@return QueryNode[], number[][]
function QueryParser:Lexer(input, sourceVersion)
  ---@type QueryNode[]
  local tokens = {}
  ---@type number[][]
  local spans = {}
  local i = 1

  local function peek(offset)
    offset = offset or 0
    return input:sub(i + offset, i + offset)
  end

  local function advance(count)
    count = count or 1
    i = i + count --[[@as number]]
  end

  local function is_whitespace(char)
    return char:match("%s") ~= nil
  end

  local function is_alphanumeric(char)
    return char:match("[^%s%c()=!<>,]+") ~= nil
  end

  local function read_word()
    local value = ""
    while i <= #input do
      local char = peek()
      if char == "~" and peek(1) == "=" then
        break
      elseif is_alphanumeric(char) or char == "_" then
        value = value .. char
        advance()
      else
        break
      end
    end
    return value
  end

  ---@param quote_char string
  ---@return string
  local function read_quoted_string(quote_char)
    local value = ""
    advance() -- Skip the opening quote
    while i <= #input do
      local char = peek()
      if char == quote_char then
        advance() -- Skip the closing quote
        return value
      elseif char == "\\" and peek(1) == quote_char then
        value = value .. quote_char
        advance(2) -- Skip the backslash and the escaped quote
      else
        value = value .. char
        advance()
      end
    end
    if sourceVersion~=nil then return value end -- native incremental quoted text
    error("Unterminated quote")
  end

  while i <= #input do
    local char = peek()
    local first = i
    local count = #tokens

    if is_whitespace(char) then
      advance()
    elseif char == "(" or char == ")" then
      table.insert(tokens, {type = "paren", value = char})
      advance()
    elseif char == "," then
      table.insert(tokens, {type = "comma", value = char})
      advance()
    elseif char == "~" and peek(1) == "=" then
      table.insert(tokens, {type = "operator", value = "~="})
      advance(2)
    elseif char == "%" and peek(1) ~= "=" then
      table.insert(tokens, {type = "arith", value = "%"})
      advance()
    elseif char == "=" or char == "<" or char == ">" or char == "%" or char == "!" then
      if char == "=" and peek(1) == "=" then
        table.insert(tokens, {type = "operator", value = "=="})
        advance(2)
      elseif char == "<" and peek(1) == "=" then
        table.insert(tokens, {type = "operator", value = "<="})
        advance(2)
      elseif char == ">" and peek(1) == "=" then
        table.insert(tokens, {type = "operator", value = ">="})
        advance(2)
      elseif char == "%" and peek(1) == "=" then
        table.insert(tokens, {type = "operator", value = "%="})
        advance(2)
      elseif char == "!" and peek(1) == "=" then
        table.insert(tokens, {type = "operator", value = "!="})
        advance(2)
      else
        table.insert(tokens, {type = "operator", value = char})
        advance()
      end
    elseif char == "'" or char == '"' then
      local quoted_string = read_quoted_string(char)
      table.insert(tokens, {type = "term", value = quoted_string, quoted = true})
    elseif is_alphanumeric(char) then
      local word = read_word()
      if word:upper() == "AND" or word:upper() == "OR" or word:upper() == "NOT" then
        table.insert(tokens, {type = "logical", value = word:upper()})
      elseif ARITH_SIGNS[word] then
        table.insert(tokens, {type = "arith", value = word})
      else
        table.insert(tokens, {type = "term", value = word})
      end
    else
      error("Unexpected character: " .. char)
    end
    if #tokens > count then
      spans[#tokens] = { first, i - 1 }
    end
  end

  return tokens, spans
end

-- CONDITIONS are the node types that are true or false for an item; the others are values.
local CONDITIONS = { logical = true, comparison = true, compare = true, term = true }

---@private
---@param tokens QueryNode[]
---@return QueryNode
function QueryParser:Parser(tokens, sourceVersion)
  local i = 1

  local function peek()
    return tokens[i]
  end

  local function advance()
    i = i + 1
  end

  local function is(type, value)
    local token = peek()
    return token ~= nil and token.type == type and (value == nil or token.value == value)
  end

  ---@param node QueryNode
  ---@return QueryNode
  local function condition(node)
    if not CONDITIONS[node.type] then
      error("Expected a comparison")
    end
    return node
  end

  ---@param node QueryNode
  ---@return QueryNode
  local function value(node)
    if CONDITIONS[node.type] then
      error("Expected a value")
    end
    return node
  end

  ---@type fun(): QueryNode
  local parse_or
  ---@type fun(): QueryNode
  local parse_sum

  -- primary: a parenthesized expression, a word (or a function called with it), or a quoted text.
  ---@return QueryNode
  local function parse_primary()
    if is("paren", "(") then
      advance()
      local expr = parse_or()
      -- A missing ")" at the end of the query is forgiven, as it always was.
      if is("paren", ")") then
        advance()
      elseif peek() then
        error("Expected )")
      end
      return expr
    elseif is("term") then
      local token = peek()
      advance()
      if not token.quoted and is("paren", "(") then
        local name = string.lower(token.value):gsub("^math%.", "")
        if not QueryParser.FUNCTIONS[name] then
          error("Unknown function: " .. token.value)
        end
        advance()
        local args = {}
        if not is("paren", ")") then
          repeat
            table.insert(args, value(parse_sum()))
            local more = is("comma")
            if more then advance() end
          until not more
        end
        if not is("paren", ")") then
          error("Expected ) after the arguments")
        end
        advance()
        return { type = "call", name = name, args = args }
      end
      return { type = "word", value = token.value, quoted = token.quoted }
    end
    error("Unexpected token: " .. (peek() and peek().type or "nil"))
  end

  ---@return QueryNode
  local function parse_unary()
    if is("arith", "-") then
      advance()
      return { type = "neg", expression = value(parse_unary()) }
    end
    return parse_primary()
  end

  -- binaryArith reads operands joined by any of signs, grouped left to right.
  ---@param signs table<string, boolean>
  ---@param next fun(): QueryNode
  ---@return QueryNode
  local function binaryArith(signs, next)
    local left = next()
    while is("arith") and signs[peek().value] do
      local op = peek().value
      advance()
      left = { type = "arith", operator = op, left = value(left), right = value(next()) }
    end
    return left
  end

  local PRODUCT = { ["*"] = true, ["/"] = true, ["%"] = true }
  local SUM = { ["+"] = true, ["-"] = true }

  local function parse_product()
    return binaryArith(PRODUCT, parse_unary)
  end

  parse_sum = function()
    return binaryArith(SUM, parse_product)
  end

  -- comparison: two values and an operator, or one condition. A word compared with a word is a
  -- plain comparison, as queries have always been read; anything else compares expressions.
  ---@return QueryNode
  local function parse_comparison()
    local left = parse_sum()
    if is("operator") then
      local op = peek().value
      advance()
      if not peek() then
        error("Expected term after operator")
      end
      local right = value(parse_sum())
      value(left)
      if left.type == "word" and right.type == "word" then
        return { type = "comparison", field = left.value, operator = op, value = right.value,
          quoted = right.quoted }
      end
      return { type = "compare", left = left, operator = op, right = right }
    end
    if left.type == "word" then
      return { type = "term", value = left.value, quoted = left.quoted }
    end
    return left
  end

  ---@return QueryNode
  local function parse_not()
    if is("logical", "NOT") then
      advance()
      return { type = "logical", operator = "NOT", expression = condition(parse_not()) }
    end
    return parse_comparison()
  end

  -- binary reads conditions joined by op, grouped left to right. NOT only comes before what it
  -- negates (parse_not), never after a term.
  ---@param op string
  ---@param next fun(): QueryNode
  ---@return QueryNode
  local function binary(op, next)
    local left = next()
    while is("logical") do
      if peek().value == "NOT" then
        error("Unexpected NOT after a term")
      end
      if peek().value ~= op then
        break
      end
      advance()
      left = { type = "logical", operator = op, left = condition(left), right = condition(next()) }
    end
    return left
  end

  -- 0.9.7 joins consecutive complete conditions with AND (query VERSION
  -- stayed 2). The lexer and expression arithmetic are unchanged source.
  local function startsCondition()
    return is('term') or is('paren','(') or is('logical','NOT')
  end
  local function parse_and()
    if sourceVersion~='0.9.7' then return binary('AND',parse_not)end
    local left=parse_not()
    while is('logical','AND') or startsCondition()do
      if is('logical','AND')then advance()end
      left={type='logical',operator='AND',left=condition(left),right=condition(parse_not())}
    end
    return left
  end

  parse_or = function()
    return binary("OR", parse_and)
  end

  local ast=condition(parse_or())
  -- Keep the legacy standalone API's strict trailing-token rejection. Both
  -- audited native versions return the first complete AST at this boundary.
  if sourceVersion==nil and peek() then error("Unconsumed tokens") end
  return ast
end


local fields={}
local function register(kind,names) for name in names:gmatch('%S+') do fields[name]=kind end end
register('number','level rarity quality id stackcount class subclass bagid slotid bindtype expansionid minlevel stacksize price upgradelevel upgrademax maxlevel total petcount petlimit slotequipped slotbest')
register('boolean','reagent isbound bound quest activequest equipment hasuse cosmetic pet scrappable upgradeable inset upgrade toy known transmoggable usable equippable collectable auctionable lootable')
register('text','name type subtype category guid expansion equipmentlocation binding tooltip bagname track appearance source')
register('list','equipmentset stat bonusid')
local aliases={ah='auctionable',ilvl='level',count='stackcount',exp='expansion',slot='equipmentlocation',bag='bagname'}
local defaults={'name','type','category','subtype','equipmentlocation','binding','tooltip'}
local function field(word) word=word:lower();return aliases[word] or (fields[word] and word) end
local operators={['=']=true,['==']=true,['!=']=true,['~=']=true,['%=']=true,['<']=true,['<=']=true,['>']=true,['>=']=true}
local function money(word)
  local g=word:match('^(%d+)g');local rest=g and word:sub(#g+2) or word
  local s=rest:match('^(%d+)s');rest=s and rest:sub(#s+2) or rest
  local c=rest:match('^(%d+)c');rest=c and rest:sub(#c+2) or rest
  if rest=='' and (g or s or c) then return (tonumber(g) or 0)*10000+(tonumber(s) or 0)*100+(tonumber(c) or 0) end
end
local function validate(node)
  if node.operator and not operators[node.operator] and node.type~='logical' and node.type~='arith' then error('unsupported-operator') end
  if (node.field and node.field:lower():sub(1,7)=='player.') or (node.value and not node.quoted and node.value:lower():sub(1,7)=='player.') then error('unsupported-player-context') end
  if node.type=='comparison' and not field(node.field) and not tonumber(node.field) and not money(node.field:lower()) then error('unsupported-field') end
  for _,k in ipairs({'left','right','expression'}) do if node[k] then validate(node[k]) end end
  for _,arg in ipairs(node.args or {}) do validate(arg) end
end
local function compare(a,op,b)
  if a==nil or b==nil then return nil end
  if op=='!=' then return not compare(a,'=',b) end
  if op=='~=' then return not compare(a,'==',b) end
  if type(a)=='table' then for _,v in ipairs(a) do if compare(v,op,b) then return true end end;return false end
  if type(b)=='table' then for _,v in ipairs(b) do if compare(a,op,v) then return true end end;return false end
  if type(a)=='boolean' or type(b)=='boolean' then
    if a=='true' then a=true elseif a=='false' then a=false end
    if b=='true' then b=true elseif b=='false' then b=false end
    return (op=='=' or op=='==') and a==b
  end
  if type(a)~=type(b) then a,b=tonumber(a),tonumber(b);if not a or not b then return false end end
  if type(a)=='string' then a,b=a:lower(),b:lower() end
  if op=='=' then if type(a)=='string' then return a:sub(1,#b)==b end;return a==b
  elseif op=='==' then return a==b
  elseif op=='%=' then return tostring(a):find(tostring(b),1,true)~=nil
  elseif op=='<' then return a<b elseif op=='<=' then return a<=b
  elseif op=='>' then return a>b elseif op=='>=' then return a>=b end
  return false
end
-- Frozen constants/search conversion policy; only copied static/localized labels.
local brief={[0]='classic','bc','wotlk','cata','mop','wod','legion','bfa','sl','df','tww','midnight',[254]='bc'}
local function expansionNumber(text)
  local found
  for id,name in pairs(brief) do if id~=254 and name==text then return id end end
  for id,name in pairs(brief) do if id~=254 and name:sub(1,#text)==text then if found then return end;found=id end end
  return found
end
local function rarityNumber(text)
  for i=0,8 do
    if text=='item_quality'..i..'_desc' or (type(_G['ITEM_QUALITY'..i..'_DESC'])=='string' and text==_G['ITEM_QUALITY'..i..'_DESC']:lower()) then return i end
  end
end
local function evaluate(ast,m)
  local reasons,seen={},{}
  local function reason(code,f,message)
    local key=code..':'..(f or '')
    if not seen[key] then reasons[#reasons+1]={code=code,field=f,message=message or code};seen[key]=true end
  end
  local function get(f)
    if f=='expansion' and not m.known[f] and m.known.expansionid then return brief[m.values.expansionid] end
    if m.known[f] then
      local v=m.values[f]
      if f=='expansionid' and v==254 then return 1 end
      if f=='equipmentlocation' and type(v)=='string' and type(_G[v])=='string' then return _G[v] end
      return v
    end
    reason('missing-metadata',f,(m.reasons or {})[f] or 'Unavailable saved metadata')
  end
  local function numeric(v)
    if type(v)=='number' and v==v and math.abs(v)<math.huge then return v end
    reason('invalid-arithmetic',nil,'Arithmetic needs finite numbers and a nonzero divisor')
  end
  local function value(node)
    if node.type=='word' then
      if node.quoted then return node.value end
      local f=field(node.value);if f then return get(f) end
      local number=tonumber(node.value) or money(node.value:lower());if number then return numeric(number) end;return node.value
    elseif node.type=='neg' then local v=value(node.expression);if v==nil then return end;v=numeric(v);return v and -v
    elseif node.type=='arith' then
      local a,b=value(node.left),value(node.right);if a==nil or b==nil then return end
      a,b=numeric(a),numeric(b);if not a or not b then return end
      local op=node.operator
      if (op=='/' or op=='%') and b==0 then numeric(nil);return end
      local v
      if op=='+' then v=a+b elseif op=='-' then v=a-b elseif op=='*' then v=a*b elseif op=='/' then v=a/b else v=a%b end
      return numeric(v)
    elseif node.type=='call' then
      local args={}
      for i,arg in ipairs(node.args) do local v=value(arg);if v==nil then return end;args[i]=numeric(v);if args[i]==nil then return end end
      if #args==0 then numeric(nil);return end
      return numeric(math[node.name](unpack(args)))
    end
  end
  local function condition(node)
    if node.type=='logical' then
      local a=condition(node.expression or node.left)
      if node.operator=='NOT' then if a~=nil then return not a end;return end
      local b=condition(node.right)
      if node.operator=='AND' then
        if a==false or b==false then return false end
        if a==nil or b==nil then return end;return true
      end
      if a==true or b==true then return true end
      if a==nil or b==nil then return end;return false
    elseif node.type=='term' then
      local unknown=false
      for _,f in ipairs(defaults) do
        local v=get(f);if v==nil then unknown=true elseif compare(v,'%=',node.value) then return true end
      end
      if not node.quoted and fields[node.value:lower()]=='boolean' then
        local v=get(node.value:lower());if v==true then return true elseif v==nil then unknown=true end
      end
      if unknown then return end;return false
    elseif node.type=='comparison' then
      local f=field(node.field)
      local a;if f then a=get(f) else a=tonumber(node.field) or money(node.field:lower());if a~=nil then a=numeric(a) end end
      local b=node.value
      local op=node.operator
      -- Plain comparisons use native evaluate_condition/isInIndex casing,
      -- including quoted plain RHS. Do not normalize ValueOf/compare expressions.
      if fields[f]=='boolean' then b=b:lower() end
      if fields[f]=='number' and not node.quoted then b=value({type='word',value=b}) end
      if f=='rarity' then b=tonumber(b) or rarityNumber(tostring(b):lower());if b==nil then return false end end
      if f=='expansion' and (op=='<' or op=='<=' or op=='>' or op=='>=' or (tonumber(b) and op~='%=')) then
        b=tonumber(b) or expansionNumber(tostring(b):lower());if b==nil then return false end;a=get('expansionid')
      end
      if f=='equipmentlocation' and not node.quoted and type(_G[b:upper()])=='string' then b=_G[b:upper()] end
      if f=='tooltip' then if op=='=' then op='%=' elseif op=='!=' then local v=compare(a,'%=',b);if v==nil then return end;return not v end end
      return compare(a,op,b)
    else return compare(value(node.left),node.operator,value(node.right)) end
  end
  local result=condition(ast)
  if result~=nil then return result,{} end
  return nil,reasons
end
function Search.Compile(query,settings)
  if type(query)~='string' then return nil,{code='invalid-query',message='Query must be text'} end
  local version=settings and settings.sourceVersion
  if version~=nil and version~='0.9.5' and version~='0.9.7' then return nil,{code='unsupported-contract',message='Unsupported source grammar'}end
  if query:match('^%s*$') then return {Match=function()return true,{} end} end
  if version=='0.9.7' then
    -- Exact Query:GroupByClause policy; no native parser/index is invoked.
    local lower=query:lower();local from,_,word=lower:find('group%s+by%s+(%w+)%s*$')
    local words={none=0,type=1,subtype=2,expansion=3,exp=3}
    if from~=nil and (from==1 or lower:sub(from-1,from-1):match('%s')) and words[word] then
      local rule=query:sub(1,from-1);if rule:find('%S') then query=rule end
    end
  end
  local ok,ast=pcall(function()local a=QueryParser:Parser(QueryParser:Lexer(query,version),version);validate(a);return a end)
  if not ok then
    local code=tostring(ast):match('(unsupported%-%w+%-?%w*)') or 'invalid-query'
    return nil,{code=code,message=tostring(ast)}
  end
  return {Match=function(_,item)return evaluate(ast,item.metadata or {values={},known={},reasons={}}) end}
end
