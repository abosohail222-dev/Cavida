// قراءة الفواتير وتقارير الموازنة بواسطة Google Gemini (مجاني) من السيرفر: المفتاح محفوظ هنا كسرّ باسم GEMINI_API_KEY ولا يصل للمتصفح.
// مسموح للمدير ومسؤولي الفروع، والمالك اللي عليه علامة «صرف بنكي». التعليمات (prompts) ثابتة هنا، فلا يمكن استخدام الدالة لأي غرض آخر.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const json = (b: unknown, status = 200) =>
  new Response(JSON.stringify(b), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

const RULES = `أعد كائن JSON صالحاً واحداً فقط بلا أي شرح أو علامات markdown. حوّل كل الأرقام (حتى الهندية ٠١٢٣) إلى أرقام غربية. لا تخمّن: إن لم يظهر رقم ضع null. التاريخ بصيغة YYYY-MM-DD (الفواتير السعودية غالباً تكتبه يوم/شهر/سنة أو يوم-شهر-سنة، يعني 02-12-2026 هو 2 ديسمبر مش 12 فبراير، فحوّله صح؛ وإن كان هجرياً فحوّله لميلادي).`;
const MULTI = `مهم: قد يحتوي الملف على عدة فواتير منفصلة (حتى في صفحة واحدة، أو فواتير متتالية من نفس المورد). أعد عنصراً مستقلاً لكل فاتورة بحسب رقمها، ولا تدمج فاتورتين، ولا تكتفِ بالأولى، ولا تكرر الفاتورة نفسها. الفاتورة الممتدة على عدة صفحات عنصر واحد. ضع "complete":false إن لم تظهر بداية الفاتورة أو إجمالياتها النهائية ضمن الصفحات المرسلة، وإلا true.`;
const PROMPT: Record<string, string> = {
  exp: `أنت تقرأ فواتير مصروفات (عربية أو إنجليزية، ضريبة القيمة المضافة غالباً 15%).\n${MULTI}\nالشكل المطلوب (القيم للتوضيح فقط):\n{"invoices":[{"date":"2026-10-12","invoice_no":"INV-1001","supplier":"اسم المورد بالعربي","total_incl_tax":1150.00,"total_tax":150.00,"total_excl_tax":1000.00,"category":"food","complete":true}]}\nحيث total_incl_tax هو الإجمالي النهائي المستحق شاملاً الضريبة.\nوحيث supplier هو اسم المورد بالعربي دائماً: لو اسمه مكتوب بالعربي في الفاتورة خد الاسم التجاري المختصر كما هو (مثلاً «نادك» أو «المراعي» بدل الاسم القانوني الطويل)، ولو مكتوب بالإنجليزي بس اكتبه بالحروف العربية أو بالاسم العربي المعروف للشركة، ومتكتبش كلمات زي شركة/مؤسسة/المحدودة/Co./Development إلا لو هي جزء من الاسم المعروف.\nوحيث category تصنيف الفاتورة من بنودها الداخلية: "food" إن كانت بنودها مواد غذائية أو مشروبات أو خامات تُستعمل في تحضير الأطعمة والمشروبات (بن، حليب، خضار، لحوم، مخبوزات، عصائر، سكر، إلخ)، و"petty" لأي شيء آخر (صيانة، مطبوعات، تنظيف، أدوات، أكواب وتغليف، مواصلات، خدمات، إلخ). إن اختلطت البنود فاختر الغالب من حيث القيمة.\n${RULES}`,
  pur: `أنت تقرأ فواتير مشتريات لكافيه (عربية أو إنجليزية، ضريبة القيمة المضافة غالباً 15%). استخرج كل بنود كل فاتورة كما هي دون دمج أو إضافة، وتجاهل صفوف المجاميع والخصم العام.\n${MULTI}\nالشكل المطلوب (القيم للتوضيح فقط):\n{"invoices":[{"date":"2026-10-12","invoice_no":"INV-1001","supplier":"اسم المورد","total_incl_tax":3220.00,"total_tax":420.00,"total_excl_tax":2800.00,"complete":true,"lines":[{"name":"بن برازيلي","qty":10,"unit":"كجم","net":1800.00,"tax":null,"total":null}]}]}\nحيث net مبلغ البند قبل الضريبة، وtax ضريبة البند إن ظهرت، وtotal إجمالي البند شاملاً الضريبة إن ظهر، وإلا null.\n${RULES}`,
  bud: `أنت تقرأ تقرير تسوية/موازنة (Reconciliation) مطبوع من جهاز نقاط البيع (الشبكة/مدى) لفرع كافيه. التقرير مقسم أقسام حسب نوع البطاقة: مدى MADA، فيزا VISA، ماستركارد MASTERCARD، أمريكان إكسبريس AMERICAN EXPRESS، ديسكفر DISCOVER، مايسترو MAESTRO، الشبكة الخليجية GCCNET، يونيون باي UNIONPAY، JCB وغيرها. القسم المكتوب فيه <NO TRANSACTIONS> أو «لا يوجد عمليات» قيمته صفر.\nمهم جداً: أرقام كل نوع بطاقة متكررة في التقرير أكتر من مرة (قسم «خادم مدى / mada HOST» فيه TOTALS، وقسم «جهاز نقاط البيع / POS TERMINAL» فيه TOTALS بنفس الرقم، وقسم «تفاصيل جهاز نقاط البيع / POS TERMINAL DETAILS» فيه P/OR بنفس الرقم). خد رقم «المجاميع / TOTALS» مرة واحدة بس لكل نوع بطاقة (من قسم mada HOST، ولو مش موجود خده من POS TERMINAL)، وماتجمعش المكرر.\nلو فيه أكتر من صورة أو ملف: لو دي أجزاء أو صفحات من نفس الإيصال (نفس رقم الجهاز ونفس وقت الطباعة) اعتبرهم إيصال واحد وماتكررش نوع بطاقة ظهر في جزءين. لو إيصالات لأجهزة مختلفة (رقم جهاز Terminal ID مختلف) رجّع كل إيصال لوحده.\nالتاريخ: تاريخ طباعة الإيصال المكتوب في آخره أو أوله.\nالشكل المطلوب (القيم للتوضيح فقط):\n{"receipts":[{"terminal":"رقم الجهاز لو ظاهر","date":"2026-01-15","time":"23:50","schemes":{"mada":5000.00,"visa":750.00,"mastercard":120.50,"amex":0,"other":0}}],"label":"مدى + فيزا + ماستر"}\nحيث كل رقم في schemes هو TOTALS لنوع البطاقة ده (مرة واحدة). أي نوع بطاقة غير المذكورين ضيفه على other.\n${RULES}`,
};
// زي تويستينو: الفواتير بموديل lite الأول (أسرع بكتير)، والموازنة بالموديل العادي علشان الدقة
const MODELS_EXP = [...new Set([Deno.env.get('GEMINI_MODEL'), 'gemini-flash-lite-latest', 'gemini-flash-latest', 'gemini-2.5-flash'].filter(Boolean) as string[])];
const MODELS_BUD = [...new Set(['gemini-flash-latest', 'gemini-flash-lite-latest', 'gemini-2.5-flash'])];
const ATTEMPT_MS = 25_000;
const MAX_B64 = 9_000_000; // حوالي 6.5 ميجابايت للملف الأصلي
const DEADLINE_MS = 130_000; // حد Supabase 150 ثانية
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    const url = Deno.env.get('SUPABASE_URL')!;
    const anon = Deno.env.get('SUPABASE_ANON_KEY')!;
    const key = Deno.env.get('GEMINI_API_KEY');
    if (!key) return json({ error: 'مفتاح Gemini مش متسجل على السيرفر (GEMINI_API_KEY).' }, 500);

    const caller = createClient(url, anon, { global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } } });
    const { data: u } = await caller.auth.getUser();
    if (!u?.user) return json({ error: 'غير مصرّح' }, 401);
    const { data: role } = await caller.rpc('my_role');
    let allowed = ['admin', 'manager'].includes(role as string);
    if (!allowed && role === 'owner') {
      const { data: bank } = await caller.rpc('my_bank');
      allowed = bank === true;
    }
    if (!allowed) return json({ error: 'غير مسموح لك بقراءة الفواتير' }, 403);

    const { kind, mime, data, files } = await req.json();
    if (!PROMPT[kind]) return json({ error: 'نوع غير معروف' }, 400);
    // ملف واحد (mime + data) أو كذا ملف (files: [{mime, data}]) يتقروا مع بعض كمستند واحد
    const list: { mime: string; data: string }[] = Array.isArray(files) ? files.slice(0, 10) : [{ mime, data }];
    if (!list.length || list.some((x) => typeof x?.data !== 'string' || !x.data)) return json({ error: 'الملف فاضي' }, 400);
    if (list.reduce((a, x) => a + x.data.length, 0) > MAX_B64) return json({ error: 'الملفات كبيرة جداً (الحد حوالي 6 ميجابايت للكل)' }, 413);
    if (list.some((x) => !/^(image\/(jpeg|png|webp|heic|heif)|application\/pdf)$/.test(String(x.mime)))) return json({ error: 'نوع الملف مش مدعوم. ارفع صور أو PDF.' }, 400);
    const multi = list.length > 1 ? `\nملحوظة: الملفات المرفقة (${list.length}) كلها صفحات مستند واحد بالترتيب، فاقرأها مع بعض.` : '';

    const body = {
      contents: [{ role: 'user', parts: [...list.map((x) => ({ inline_data: { mime_type: x.mime, data: x.data } })), { text: PROMPT[kind] + multi }] }],
      generationConfig: { temperature: 0, responseMimeType: 'application/json' } as Record<string, unknown>,
    };
    const t0 = Date.now();
    const seen: string[] = [];
    let busy = false, quota = false;
    for (const model of kind === 'bud' ? MODELS_BUD : MODELS_EXP) {
      const gc = { ...body.generationConfig } as Record<string, unknown>;
      // التفكير بيبطّأ القراءة جداً: نقفله في 2.5، وأقل مستوى في الموديلات الأحدث
      gc.thinkingConfig = model.startsWith('gemini-2.5') ? { thinkingBudget: 0 } : { thinkingLevel: 'low' };
      for (let attempt = 0; attempt < 2; attempt++) {
        const left = DEADLINE_MS - (Date.now() - t0);
        if (left < 12_000) break;
        const ac = new AbortController();
        const tm = setTimeout(() => ac.abort(), Math.min(model.includes('lite') ? ATTEMPT_MS : 40_000, left - 5_000));
        const ta = Date.now();
        let st = 0, t = '';
        try {
          const r = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json', 'x-goog-api-key': key },
            body: JSON.stringify({ ...body, generationConfig: gc }),
            signal: ac.signal,
          });
          st = r.status; t = await r.text();
        } catch (e) {
          if ((e as Error).name !== 'AbortError') throw e;
          st = -1;
        } finally { clearTimeout(tm); }
        seen.push(`${model}:${st === -1 ? 'timeout' : st}:${Math.round((Date.now() - ta) / 1000)}s`);
        if (st >= 200 && st < 300) {
          let j: any = {};
          try { j = JSON.parse(t); } catch { /* */ }
          const text = (j?.candidates?.[0]?.content?.parts ?? []).map((p: any) => p?.text ?? '').join('').trim();
          if (text) {
            console.log(kind + '-read', JSON.stringify({ model, files: list.length, ms: Date.now() - t0, attempts: seen, text: text.slice(0, kind === 'bud' ? 800 : 200) }));
            return json({ text, model });
          }
          break;
        }
        if (st === 401 || st === 403) return json({ error: 'مفتاح Gemini مش شغال (' + st + '). اعمل مفتاح جديد من Google AI Studio.' }, 502);
        if (st === 429) { quota = true; break; }
        if (st === -1) { busy = true; break; } // اتأخر: نجرب الموديل اللي بعده بدل ما نعيد نفس الموديل
        if (st === 503 || st === 500 || st === 504) { busy = true; if (attempt === 0) { await sleep(1500); continue; } break; }
        if (st === 400) console.log('read-invoice 400', model, t.slice(0, 300));
        break;
      }
    }
    console.log('read-invoice attempts', seen.join(' | '));
    if (busy) return json({ error: 'خدمة Gemini عليها ضغط دلوقتي. جرّب تاني بعد دقايق.' }, 503);
    if (quota) return json({ error: 'الحد المجاني لقراءة الفواتير خلص مؤقتاً. جرّب بعد شوية أو بكرة، أو اكتب الفاتورة يدوي.' }, 429);
    return json({ error: 'تعذّرت قراءة الفاتورة (' + seen.join('، ') + ').' }, 502);
  } catch (e) {
    return json({ error: String((e as Error).message ?? e) }, 500);
  }
});
