// Scope lossless decompression to this game's WASM and PCK requests.
(()=>{
  const root=new URL('.',document.currentScript.src)
  const assets=window.SwordCompressedAssets||{}
  const originalFetch=window.fetch.bind(window)
  let fallback
  function loadFallback(){
    if(!fallback)fallback=new Promise((resolve,reject)=>{
      const script=document.createElement('script')
      script.src=new URL('pako_inflate.js',root).href
      script.onload=()=>resolve(window.SwordInflate)
      script.onerror=()=>reject(Error('无法加载解压组件，请重新加载游戏'))
      document.head.append(script)
    })
    return fallback
  }
  async function unpack(response){
    if(!response.body){
      const bytes=new Uint8Array(await response.arrayBuffer())
      if(bytes[0]!==31||bytes[1]!==139)return bytes
      return (await loadFallback())(bytes)
    }
    const reader=response.body.getReader(),prefix=[]
    let size=0
    while(size<2){
      const part=await reader.read()
      if(part.done)break
      prefix.push(part.value)
      size+=part.value.length
    }
    const first=prefix[0]?.[0],second=prefix[0]?.length>1?prefix[0][1]:prefix[1]?.[0]
    const stream=new ReadableStream({
      start(controller){for(const part of prefix)controller.enqueue(part)},
      async pull(controller){
        try{
          const part=await reader.read()
          if(part.done)controller.close()
          else controller.enqueue(part.value)
        }catch(error){controller.error(error)}
      },
      cancel(reason){return reader.cancel(reason)}
    })
    // Some hosts already decode .gz responses through Content-Encoding.
    if(first!==31||second!==139)return stream
    if(typeof DecompressionStream==='function')return stream.pipeThrough(new DecompressionStream('gzip'))
    const inflate=await loadFallback()
    return inflate(new Uint8Array(await new Response(stream).arrayBuffer()))
  }
  window.fetch=async(input,options)=>{
    const url=new URL(typeof input==='string'||input instanceof URL?input:input.url,document.baseURI)
    const name=url.pathname.slice(root.pathname.length)
    const asset=url.origin===root.origin&&url.pathname.startsWith(root.pathname)?assets[name]:null
    const method=options?.method||(input instanceof Request?input.method:'GET')
    if(!asset||method.toUpperCase()!=='GET')return originalFetch(input,options)
    url.pathname+='.gz'
    const request=input instanceof Request?new Request(url,input):url
    const response=await originalFetch(request,options)
    if(!response.ok)return response
    const body=await unpack(response)
    const headers=new Headers(response.headers)
    headers.delete('Content-Encoding')
    headers.delete('Content-Length')
    headers.set('Content-Length',String(asset.size))
    headers.set('Content-Type',name.endsWith('.wasm')?'application/wasm':'application/octet-stream')
    return new Response(body,{status:response.status,statusText:response.statusText,headers})
  }
})()
