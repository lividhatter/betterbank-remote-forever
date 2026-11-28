local _,ns=...
-- Owned passive paint operations adapted from BetterBags sonata/apply.lua,
-- next/style.lua; MIT notice is included in OfflineLayout.lua and docs/THIRD-PARTY-NOTICES.md.
local Style={};ns.OfflineStyle=Style
function Style.Font(widget,spec)
 if not spec then return end
 widget:SetFont(spec.file,spec.size,spec.flags) -- blank flags are authoritative
 widget:SetTextColor(unpack(spec.color));widget:SetShadowColor(unpack(spec.shadow.color))
 widget:SetShadowOffset(spec.shadow.x,spec.shadow.y);widget:SetJustifyH(spec.justifyH);widget:SetJustifyV(spec.justifyV)
end
function Style.Color(skin,ref,alpha)
 local c=type(ref)=='string' and skin.palette[ref] or ref
 c=type(c)=='table' and c or {1,1,1,1}
 return c[1] or c.r or 1,c[2] or c.g or 1,c[3] or c.b or 1,(alpha or 1)*(c[4] or c.a or 1)
end
function Style.Paint(texture,spec,skin)
 texture:Hide();texture:SetTexture(nil);texture:SetTexCoord(0,1,0,1);texture:SetVertexColor(1,1,1,1)
 texture:SetAlpha(1);texture:SetBlendMode('BLEND');texture:SetDesaturated(false);texture:SetHorizTile(false);texture:SetVertTile(false)
 if texture.ClearTextureSlice then texture:ClearTextureSlice()end
 if not spec then return end
 if type(spec)=='string' then spec={Color=spec}end
 local h,v=spec.HorizTile and 'REPEAT' or nil,spec.VertTile and 'REPEAT' or nil
 if spec.Atlas then texture:SetAtlas(spec.Atlas,false,nil,nil,h,v)
 elseif spec.Texture then texture:SetTexture(skin.textures[spec.Texture] or spec.Texture,h,v)
 elseif spec.Color then texture:SetColorTexture(Style.Color(skin,spec.Color))else return end
 if spec.TexCoords then texture:SetTexCoord(unpack(spec.TexCoords))end
 if spec.VertexColor then texture:SetVertexColor(Style.Color(skin,spec.VertexColor))end
 texture:SetAlpha(spec.Alpha or 1);texture:SetBlendMode(spec.BlendMode or 'BLEND');texture:SetDesaturated(spec.Desaturated==true)
 texture:SetHorizTile(spec.HorizTile==true);texture:SetVertTile(spec.VertTile==true)
 if spec.SliceMargins and texture.SetTextureSliceMargins then local m=spec.SliceMargins;texture:SetTextureSliceMargins(m.Left or 0,m.Top or 0,m.Right or 0,m.Bottom or 0);texture:SetTextureSliceMode(Enum.UITextureSliceMode[spec.SliceMode or 'Stretched'])end
 texture:Show()
end


function Style.Unsupported(skin)
 if skin.next and ns.OfflineNext then return ns.OfflineNext.Unsupported(skin)end
 if skin.classic and ns.OfflineClassic then return ns.OfflineClassic.Unsupported(skin)end
 local paths={}
 local function add(path,value)if value~=nil and value~=false then paths[#paths+1]=path end end
 if skin.next then
  for key,value in pairs(skin.next)do
   if key=='panel' then for k,v in pairs(value)do if k~='Fill' then add('style.next.panel.'..k,v)end end
   elseif key=='search' then for k,v in pairs(value)do if k~='Fill' and k~='TextFont' then add('style.next.search.'..k,v)end end
   elseif key~='motion' then add('style.next.'..key,value)
   else add('style.next.motion',value)end
  end
 elseif skin.classic then
  for key,value in pairs(skin.classic)do if key~='text' then add('style.classic.'..key,value)end end
 end
 table.sort(paths);return paths
end

function Style.Surface(frame,spec,skin)
 if not frame.offlineFill then frame.offlineFill=frame:CreateTexture(nil,'BACKGROUND');frame.offlineFill:SetAllPoints(frame)end
 Style.Paint(frame.offlineFill,spec,skin)
end
