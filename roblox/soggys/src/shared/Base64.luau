--!native
-- Turns text back into the numbers it was made from.

local LETTERS = {}
for i = 1, 64 do
	LETTERS[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1
end

return function(text)
	local out = buffer.create(#text // 4 * 3)
	local at = 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local n = LETTERS[a] * 262144 + LETTERS[b] * 4096 + (LETTERS[c] or 0) * 64 + (LETTERS[d] or 0)
		buffer.writeu8(out, at, n // 65536)
		buffer.writeu8(out, at + 1, n // 256 % 256)
		buffer.writeu8(out, at + 2, n % 256)
		at += 3
	end
	return out
end
