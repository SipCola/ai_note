extends RefCounted

static func valid(d):
	return d is Dictionary and d.get("bag") is Array and d.bag.size()>0 and d.get("items") is Array and d.get("eq",-1)>=0 and d.eq<d.bag.size() and d.bag[d.eq] is Dictionary and d.has("step") and d.has("molds")

static func pack_state(d):
	var raw=var_to_bytes(d)
	var payload=Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	return payload.sha256_text()+":"+payload

static func unpack_state(text):
	if text.length()<66 or text[64]!=":" or text.substr(65).sha256_text()!=text.left(64):
		return null
	var bytes=Marshalls.base64_to_raw(text.substr(65)).decompress_dynamic(16777216,FileAccess.COMPRESSION_DEFLATE)
	if bytes.is_empty():
		return null
	var d=bytes_to_var(bytes)
	return d if valid(d) else null

static func read_slot(path):
	for suffix in ["",".tmp",".1",".2",".3"]:
		if FileAccess.file_exists(path+suffix):
			var d=unpack_state(FileAccess.get_file_as_string(path+suffix))
			if d!=null:
				return d
	return null

static func exists(path):
	for suffix in ["",".tmp",".1",".2",".3"]:
		if FileAccess.file_exists(path+suffix):
			return true
	return false

static func write_slot(path,d):
	var text=pack_state(d)
	var tmp=path+".next"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if !f:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(tmp)!=text or unpack_state(text)==null:
		return false
	if DirAccess.rename_absolute(tmp,path+".tmp")!=OK:
		return false
	for i in [2,1,0]:
		var src=path+("."+str(i) if i else "")
		if FileAccess.file_exists(src) and unpack_state(FileAccess.get_file_as_string(src))!=null:
			if DirAccess.rename_absolute(src,path+"."+str(i+1))!=OK:
				return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK

static func write_current(path,d):
	var text=pack_state(d)
	var tmp=path+".next"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if !f:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(tmp)!=text or unpack_state(text)==null:
		return false
	return DirAccess.rename_absolute(tmp,path)==OK
