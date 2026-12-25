import json, threading, http.server, functools
from playwright.sync_api import sync_playwright
srv=http.server.ThreadingHTTPServer(("127.0.0.1",8765),functools.partial(http.server.SimpleHTTPRequestHandler,directory="."))
threading.Thread(target=srv.serve_forever,daemon=True).start()
replies=[{"role":"Your teacher","scene":"In the office after class","difficulty":2,"opening":"Yes, how can I help you?","success":"Ask clearly with a reason"},
 {"observation":"Clear request with a reason.","score":8,"action":"push_back","reply":"Why should I give you more time?","tip":"Offer a new date."},
 {"score":8,"strength":"Polite","weakness":"Did not offer a new date","better_sentence":"Could I submit it on Monday?","next_practice":"Negotiate a date"}]
busy=[1,1,1]; seen=[]
def fake(route):
    u=route.request.url
    if "generateContent" in u: seen.append(route.request.post_data)
    if "generateContent" in u and busy:
        busy.pop(); return route.fulfill(status=503,json={"error":{"message":"high demand"}})
    if "generateContent" in u:
        route.fulfill(json={"candidates":[{"content":{"parts":[{"text":json.dumps(replies.pop(0))}]}}]})
    else:
        route.fulfill(json={"models":[{"name":"models/gemini-2.0-flash","supportedGenerationMethods":["generateContent"]},{"name":"models/gemini-2.5-flash","supportedGenerationMethods":["generateContent"]}]})
with sync_playwright() as p:
    g=p.chromium.launch().new_page(viewport={"width":390,"height":844},device_scale_factor=2)
    errs=[]; g.on("pageerror",lambda e:errs.append(str(e)))
    g.route("https://generativelanguage.googleapis.com/**",fake)
    g.goto("http://127.0.0.1:8765/")
    g.fill("#key","fake"); g.fill("#person","Dr. Test"); g.select_option("#lang","ur-PK"); g.select_option("#preset",index=1); g.screenshot(path="1.png")
    g.click("#start"); g.wait_for_selector("#chat:visible")
    g.fill("#msg","<b>Sir</b>, can I have two more days? I was ill."); g.click("#send"); g.wait_for_selector(".coach")
    assert g.inner_text("#level")=="3" and g.inner_text("#score")=="8" and g.locator("#log b").count()==0
    g.screenshot(path="2.png")
    replies.insert(0,{"suggestion":"Could I submit on Monday?"}); g.click("#hint"); g.wait_for_selector("text=You could say")
    g.click("#end"); g.wait_for_selector("#report:visible"); g.screenshot(path="3.png")
    assert "new date" in g.inner_text("#memory"); assert not errs,errs; assert not busy; assert "Dr. Test" in seen[-4] and "Urdu" in seen[-1]; assert "8/10" in g.inner_text("#progress")
    print("ALL TESTS PASSED")
srv.shutdown()
