# استوديو الفيديو — فكرة ← فيديو جاهز

خمس أدوات مربوطة بكلود في هذا المشروع. اكتب لكلود فكرتك (مثلاً: «سوّ لي فيديو عن تاريخ القهوة بالسعودي، ريلز ٦٠ ثانية»)
وسيشغّل مهارة `video-studio` التي تمرّ على الأدوات بالترتيب:

| # | الأداة | دورها | المصدر |
|---|---|---|---|
| ١ | **OpenMontage** | السكربت والصوت والمونتاج | [OpenMontageInc/OpenMontage](https://github.com/OpenMontageInc/OpenMontage) |
| ٢ | **Lemo-Opuscar** | الستايل (٩٩ ستايل سينمائي بالكود) | [lemomo-ai/lemo-opuscar](https://github.com/lemomo-ai/lemo-opuscar) |
| ٣ | **Remotion** | الموشن والعناوين والكابشن | [remotion.dev](https://www.remotion.dev) · [remotion-dev/skills](https://github.com/remotion-dev/skills) |
| ٤ | **Earshot** | المؤثرات الصوتية من وصف بالكلام | [Leonxlnx/earshot](https://github.com/Leonxlnx/earshot) |
| ٥ | **VideoLingo** | الترجمة والسب تايتل والدبلجة | [Huanshere/VideoLingo](https://github.com/Huanshere/VideoLingo) |

## كيف ارتبطت بكلود

- `.claude/settings.json` يضيف إضافتَي **Earshot** و**Lemo-Opuscar** من متاجرهما الرسمية (يطلب كلود موافقتك على الثقة بالمشروع أول مرة).
- `.claude/skills/remotion-*` مهارات **Remotion** الرسمية (مثبّتة بـ `npx skills add remotion-dev/skills`، والقفل في `skills-lock.json`).
- `.claude/skills/video-studio/` المهارة التي تربط الخمس في خط إنتاج واحد.
- `video-studio/setup.sh` يثبّت الأدوات نفسها في `video-studio/vendor/` (خارج git).

## التثبيت

```bash
bash video-studio/setup.sh          # OpenMontage + Lemo-Opuscar + Earshot (دقيقة تقريباً)
bash video-studio/setup.sh lingo    # + VideoLingo (ثقيل: عدة غيغابايت)
bash video-studio/setup.sh check    # ما المثبّت
```

## المفاتيح (اختيارية)

- OpenMontage: `video-studio/vendor/openmontage/.env` لمزوّدي الصوت والصور السحابيين (يعمل بدونها بصوت Piper المحلي).
- VideoLingo: يحتاج مفتاح LLM متوافق مع OpenAI في `video-studio/vendor/videolingo/config.yaml` للترجمة.

لا تضع المفاتيح داخل هذا المستودع.

## الرخص

OpenMontage بترخيص AGPL-3.0، وVideoLingo بترخيص Apache-2.0، وEarshot بترخيص MIT. أما Lemo-Opuscar فكوده MIT وأمثلته CC-BY-NC-4.0 (لا تُستخدم تجارياً)،
وRemotion مجاني للأفراد والجهات حتى ٣ أشخاص، وما فوق ذلك يحتاج رخصة شركة.
