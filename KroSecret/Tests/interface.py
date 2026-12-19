"""Browser test for the bundled interface and the standalone preview."""

import os
from pathlib import Path

from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
with sync_playwright() as p:
    kw = {"executable_path": os.environ["CHROME"]} if os.getenv("CHROME") else {}
    b = p.chromium.launch(
        args=[
            "--use-fake-ui-for-media-stream",
            "--use-fake-device-for-media-stream",
            "--autoplay-policy=no-user-gesture-required",
        ],
        **kw,
    )
    for native in [False, True]:
        page = b.new_page(viewport={"width": 390, "height": 844})
        errors = []
        page.set_default_timeout(6200)
        page.on("pageerror", lambda e: errors.append(str(e)))
        if native:
            page.add_init_script(
                "window.calls=[];window.webkit={messageHandlers:{consoleBus:{postMessage(m){window.calls.push(m)}}}}"
            )
        page.goto(
            (
                (root / "Web/index.html")
                if native
                else (root.parent / "KroSecret-XP-Preview.html")
            ).as_uri()
        )
        for width, height, top, bottom in [
            (375, 667, 20, 0),
            (375, 812, 44, 34),
            (390, 844, 47, 34),
            (393, 852, 59, 34),
            (402, 874, 62, 34),
            (414, 896, 48, 34),
            (430, 932, 59, 34),
        ]:
            page.set_viewport_size({"width": width, "height": height})
            result = page.evaluate(
                """([top,bottom])=>{
             const s=document.querySelector('#shell');s.style.paddingTop=top+'px';s.style.paddingBottom=bottom+'px';
             const m=document.querySelector('main');
             return [m.scrollWidth-m.clientWidth,m.scrollHeight-m.clientHeight,document.querySelector('.fx').offsetHeight];
            }""",
                [top, bottom],
            )
            print(width, height, "overflow, tile height:", result)
            assert result[0] <= 1 and result[1] < 25
        assert page.locator(".tile").count() == 9
        assert page.evaluate("v.length===39")
        page.evaluate("restore(JSON.stringify({v:[-1,...base.slice(1,13)]}))")
        assert page.evaluate("v[0]===6")
        page.click("[data-act=chain]")
        page.click("[data-act=pair]")
        assert page.evaluate("v[24]===1&&v[8]===1&&v[25]===6")
        page.fill("#s13", "45")
        page.fill("#s1", "0")
        rect = page.locator("#hold").bounding_box()
        page.mouse.move(rect["x"] + 5, rect["y"] + 5)
        page.mouse.down()
        assert page.evaluate("v[1]===100")
        page.mouse.move(1, 1)
        page.mouse.up()
        assert page.evaluate("v[1]===0")
        for index, sw in [(4, 33), (5, 36), (6, 14), (7, 28), (8, 18)]:
            page.click(f'[data-act=detail][data-k="{index}"]')
            if sw == 33:
                page.select_option("#s34", "60")
            if sw == 36:
                page.select_option("#s37", "7")
            if sw == 18:
                page.select_option("#s22", "2")
            page.click("[data-act=enable]")
            assert page.evaluate(f"v[{sw}]===1")
        assert page.evaluate("v[34]===60&&v[37]===7&&v[22]===2")
        for sw in (33, 36, 14, 28, 18):
            page.click(f'[data-act=switch][data-k="{sw}"]')
        page.click("#modes")
        if native:
            page.click("[data-act=modes]")
            assert page.evaluate("calls.some(m=>m.action==='modes')")
            page.evaluate(
                "receive({event:'micMode',running:true,preferred:1,active:2})"
            )
            assert "عزل الصوت" in page.inner_text(
                "#modeDetails"
            ) and "النطاق الواسع" in page.inner_text("#modeDetails")
        page.click("[data-act=close]")
        page.click("[data-act=next]")
        page.click("#preset")
        assert page.locator("#sheetBody .presets button").count() == 15
        page.click('[data-act=select][data-k="10"]')
        assert page.inner_text("#preset-name") == "Jazz Club"
        page.click('[data-act=detail][data-k="0"]')
        page.fill("#s4", "335")
        page.click("[data-act=enable]")
        page.click("[data-act=save]")
        page.fill("#title", "صوت الليل")
        page.click("[data-act=confirm]")
        page.click("nav [data-act=library]")
        page.click("[data-act=recall]")
        assert page.evaluate("v[4]===335&&v[9]===1&&v[13]===45&&v[24]===1&&v[34]===60")
        if not native:
            assert page.evaluate("ctx===undefined")
            page.click("#try")
            page.click("[data-act=record]")
            page.wait_for_selector("#clock")
            page.wait_for_timeout(460)
            page.click("[data-act=done]")
            page.wait_for_selector("[data-act=dry]")
            assert page.evaluate("ctx!==undefined&&clip!==null&&clip.length>0")
            page.click("[data-act=close]")
        page.click("#try")
        page.click("[data-act=demo]")
        page.wait_for_selector('[data-act="wet"].on')
        page.click("[data-act=dry]")
        page.wait_for_selector('[data-act="dry"].on')
        assert page.evaluate("playing!==null")
        page.click("[data-act=wet]")
        page.wait_for_selector('[data-act="wet"].on')
        page.evaluate("window.comparison=playing")
        page.fill("#compares1", "100")
        page.fill("#compares1", "0")
        assert page.evaluate("playing===window.comparison&&!!playing&&v[1]===0")
        page.click("[data-act=audition]")
        if native:
            assert page.evaluate("""()=>{
              const requests=calls.filter(m=>m.action==='preview');
              const last=requests.at(-1);
              receive({event:'previewEnd',id:requests[0].id});
              receive({event:'previewLevel',id:last.id,peak:0.6});
              return !ctx && !wasm && requests.length===4 && requests[1].dry &&
                last.loop && loopNode.id===last.id && atob(last.audio).length===48000*2*4;
            }""")
        page.wait_for_selector("#levels .on")
        page.click("[data-act=next]")
        page.fill("#s2", "10")
        page.click("#try")
        assert page.evaluate("!clip && !loopNode")
        if not native:
            page.reload()
            assert page.evaluate("library[0].name==='صوت الليل'")
            page.click("nav [data-act=rooms]")
            assert not page.locator("[data-act=login]").count()
        else:
            page.evaluate("""()=>{
              receive({event:'config',tg:true,dc:true,storage:''});
              receive({event:'auth',service:'tg',step:'ready',name:'Test'});
              receive({event:'rooms',items:[{id:'-31',name:'Voice <1>'}]});
            }""")
            page.click("nav [data-act=rooms]")
            page.click("[data-act=join]")
            assert page.evaluate("calls.some(m=>m.action==='join'&&m.id==='-31')")
            page.evaluate(
                "receive({event:'joining',name:'Voice'});receive({event:'live',name:'Voice',service:'tg',locked:false})"
            )
            assert page.locator("#speaker").is_visible()
            page.click("#speaker")
            assert page.evaluate("calls.some(m=>m.action==='speaker'&&m.value===true)")
            page.evaluate("receive({event:'speaker',value:true})")
            assert page.locator("#speaker").get_attribute("aria-pressed") == "true"
            page.click("#mute")
            assert page.evaluate("calls.some(m=>m.action==='mute'&&m.value===false)")
            page.evaluate("receive({event:'muted',value:true,locked:true})")
            page.click("#mute")
            assert page.evaluate("calls.some(m=>m.action==='hand')")
            page.click("#leave")
            page.evaluate("receive({event:'left'})")
            page.click("nav [data-act=rooms]")
            page.click("[data-act=dc]")
            page.evaluate(
                "receive({event:'auth',service:'dc',step:'ready',name:'Tester'});receive({event:'servers',items:[{id:'5',name:'Voice'}],ok:true})"
            )
            page.click("[data-act=guild]")
            page.evaluate(
                "receive({event:'channels',guild:'5',items:[{id:'6',name:'One'}],ok:true})"
            )
            page.click("[data-act=restricted]")
            assert not page.evaluate(
                "calls.some(m=>m.action==='join'&&m.service==='dc')"
            )
            page.click("[data-act=external]")
            assert page.evaluate(
                "calls.some(m=>m.action==='openDiscord'&&m.guild==='5'&&m.channel==='6')"
            )
            page.click("[data-act=createLobby]")
            assert page.evaluate("calls.some(m=>m.action==='createLobby')")
            page.evaluate(
                "receive({event:'live',service:'dc',name:'Kro'});receive({event:'members',count:2})"
            )
            page.click("[data-act=callPanel]")
            assert "2" in page.inner_text("#who")
            page.fill("#outputLevel", "33")
            page.click("[data-act=shareLobby]")
            assert page.evaluate(
                "calls.some(m=>m.action==='shareLobby')&&calls.some(m=>m.action==='outputLevel'&&m.value===33)"
            )
            page.evaluate("receive({event:'left'})")
        page.evaluate(
            "restore(JSON.stringify({v:base.slice(0,13),library:[{name:'legacy',v:base.slice(0,13)}]}))"
        )
        assert page.evaluate("v.length===39&&library[0].v.length===39&&v[24]===0")
        assert not errors, errors
        print(
            "Interface passed",
            "with mock iOS bridge" if native else "standalone with synthetic mic",
        )
        page.close()
    b.close()
