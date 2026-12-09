(() => {
  const API = "http://127.0.0.1:8765";
  const $ = id => document.getElementById(id);
  let recorder=null, chunks=[], stream=null, startedAt=0, timer=null;
  const status=(s)=>$("voiceStatus").textContent=s;
  const output=(s)=>$("voiceOutput").textContent=s;
  async function check() {
    try {
      const r=await fetch(API+"/health",{cache:"no-store"});
      if(!r.ok) throw new Error("HTTP "+r.status);
      const data=await r.json();
      status(data.ready ? "Локальный ИИ готов" : "Сервис запущен, модель не готова");
      $("voiceRecord").disabled=!data.ready;
      if(data.ready) output("Готов. Нажми «Начать говорить», произнеси просьбу и нажми кнопку ещё раз.");
    } catch(e) {
      status("Локальный сервис не найден");
      $("voiceRecord").disabled=true;
      output("Сервис не запущен. Установи и запусти voice-local на этом компьютере. Основная версия конструктора не затрагивается.");
    }
  }
  function stateSnapshot(){ return window.CADVoiceAPI?.getState?.() || {}; }
  async function startRecording(){
    stream=await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:true,noiseSuppression:true}});
    chunks=[];
    const preferred=MediaRecorder.isTypeSupported("audio/webm;codecs=opus")?"audio/webm;codecs=opus":"";
    recorder=new MediaRecorder(stream,preferred?{mimeType:preferred}:{});
    recorder.ondataavailable=e=>{if(e.data.size)chunks.push(e.data)};
    recorder.onstop=sendRecording;
    recorder.start();
    startedAt=Date.now();
    $("voiceRecord").textContent="■ Завершить запись";
    $("voiceRecord").classList.add("recording");
    status("Слушаю…");
    timer=setInterval(()=>$("voiceTimer").textContent=Math.floor((Date.now()-startedAt)/1000)+" сек.",250);
  }
  async function stopRecording(){
    if(recorder && recorder.state!=="inactive") recorder.stop();
    clearInterval(timer);
    stream?.getTracks().forEach(t=>t.stop());
    stream=null;
    $("voiceRecord").disabled=true;
    $("voiceRecord").textContent="Обрабатываю…";
    $("voiceRecord").classList.remove("recording");
    status("Распознаю речь и анализирую проект…");
  }
  async function sendRecording(){
    try{
      const blob=new Blob(chunks,{type:recorder.mimeType||"audio/webm"});
      if(blob.size<1500) throw new Error("Запись слишком короткая. Попробуй ещё раз.");
      const form=new FormData();
      form.append("audio",blob,"request.webm");
      form.append("context",JSON.stringify(stateSnapshot()));
      const r=await fetch(API+"/api/voice",{method:"POST",body:form});
      if(!r.ok) throw new Error((await r.text()).slice(0,500));
      const data=await r.json();
      const transcript=data.transcript||"";
      output("Ты: "+transcript+"\nПомощник: "+(data.reply||""));
      if(Array.isArray(data.actions)){
        for(const action of data.actions){
          try{window.CADVoiceAPI.execute(action)}
          catch(e){output($("voiceOutput").textContent+"\nНе выполнено: "+e.message)}
        }
      }
      status("Готов");
    }catch(e){status("Ошибка");output("Не удалось обработать запрос: "+e.message)}
    finally{
      $("voiceRecord").disabled=false;
      $("voiceRecord").textContent="● Начать говорить";
      $("voiceTimer").textContent="Готов к следующему запросу";
      check();
    }
  }
  $("voiceRecord").addEventListener("click",async()=>{
    try{if(recorder&&recorder.state==="recording") await stopRecording(); else await startRecording()}
    catch(e){status("Нет доступа к микрофону");output(e.message)}
  });
  document.addEventListener("DOMContentLoaded",check);
  window.addEventListener("focus",check);
  setInterval(()=>{if(!recorder||recorder.state!=="recording")check()},15000);
})();