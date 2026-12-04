# Spanish → English / Arabic: before and after

Hy-MT3 7B (+ Egyptian adapter for Egyptian), same machine. **Before** = the prompt and sampling the app used until 2026-12-04 (temperature 0.7, two runs shown when they differed). **After** = the current app (`app/assets/prompt_spec.json`, greedy decoding). Produced by `bench/reverse/run.py app final`.

What changed:

- **Prompt for translating out of Spanish.** The old instruction was written for translating *into* Spanish ("tu or usted"), which made the model turn *le dije* ("I told him") into "I told you". The new one explains Spanish pronoun-drop, keeps he/she/you as in the source, and asks for Modern Standard Arabic without dialect (it used to drift into Egyptian).
- **Idiom hints.** Hints are now given as meanings the model inflects ("I messed up", not "I put one's foot in it"). Egyptian targets get Egyptian hints instead of MSA ones. 55 Spanish entries now, including regional slang from Spain, Mexico, Argentina and other Latin American countries, plus phrases that go back to their Egyptian idiom (*es muy gracioso* → دمه خفيف) so a translation flipped back returns to the original.
- **Greedy decoding.** The same sentence always gets the same translation; random sampling occasionally produced an insult or a runaway "ههههه…".
- **Output check.** A translation in the wrong language, or one that repeats the instructions, is retried once with Hy-MT's minimal prompt. Fully vowelled MSA is shown without the short vowels.
- **Cache version.** Old cached translations are not reused after the prompt changes.

## Spanish sources

**r01>en** · general  
Estoy hecho polvo, me voy a la cama.  
*expected:* exhausted (not dust); going to bed  
before: I'm exhausted, worn out; I'm going to bed.  
after: I'm completely exhausted; I'm going to bed.

**r01>ar** · general  
Estoy hecho polvo, me voy a la cama.  
*expected:* exhausted (not dust); going to bed  
before: أنا منهك تمامًا، راح أروح السرير.  
after: أنا منهك تمامًا، أذهب إلى الفراش.

**r01>ar-EG** · general  
Estoy hecho polvo, me voy a la cama.  
*expected:* exhausted (not dust); going to bed  
before: انا منهك تمامًا، راح انام.  /  أنا منهك تمامًا، أنا رايح أنام.  
after: أنا مهدود، رايح أنام.

**r02>en** · friendly  
¡Qué guay! Me mola mucho tu chaqueta nueva.  
*expected:* how cool; I really like your new jacket  
before: How cool! I absolutely love your new jacket.  
after: That's so cool! I really like your new jacket.

**r02>ar-EG** · friendly  
¡Qué guay! Me mola mucho tu chaqueta nueva.  
*expected:* how cool; I really like your new jacket  
before: رائع جدًا. أنا بحب جاكيتك الجديد.  /  رائع جدًا! بجد أحب الجاكيت الجديد بتاعك.  
after: جامد أوي! عاجبني جدا الجاكت الجديد بتاعك.

**r03>en** · friendly  
No me tomes el pelo, ¿de verdad te han ascendido?  
*expected:* don't pull my leg / are you kidding me; really promoted?  
before: Don't pull my leg, you actually got promoted?  /  Come on, don't mess with me—did you actually get promoted?  
after: Come on, you're not messing with me—did they actually promote you?

**r03>ar-EG** · friendly  
No me tomes el pelo, ¿de verdad te han ascendido?  
*expected:* don't pull my leg / are you kidding me; really promoted?  
before: بلاش بقى، انت فعلا اترقيت؟  /  ماتقوليش إنك اترقيت بجد؟  
after: ما تهزرش معايا، إنت فعلاً اترقيت؟

**r04>en** · friendly  
¡Qué chévere! Ahorita te paso la dirección por WhatsApp.  
*expected:* how cool/great; I'll send you the address right away on WhatsApp  
before: Awesome! I'll send you the address over on WhatsApp right now.  /  Awesome! I'll send you the address on WhatsApp right now.  
after: Awesome! I'll send you the address over on WhatsApp right now.

**r04>ar-EG** · friendly  
¡Qué chévere! Ahorita te paso la dirección por WhatsApp.  
*expected:* how cool/great; I'll send you the address right away on WhatsApp  
before: يا سلام! حالا ابعتلك العنوان على واتساب.  /  تمام يا عم. حأبعتلك العنوان على واتساب.  
after: حلو أوي! دلوقتي هبعتلك العنوان على واتساب.

**r05>en** · friendly  
Está padrísimo el concierto, güey, no manches.  
*expected:* the concert is awesome, dude, no way/seriously  
before: This concert is totally awesome, man, no way.  /  This concert is so sick, man, no way.  
after: This concert is so awesome, dude, no way, seriously?

**r05>ar-EG** · friendly  
Está padrísimo el concierto, güey, no manches.  
*expected:* the concert is awesome, dude, no way/seriously  
before: حفلة جامدة جدا يا صاحبي  /  الحفلة جامدة، يا صاحبي، ما تقولش كده.  
after: الحفلة جامدة أوي يا عم، بجد؟!

**r06>en** · friendly  
Che, ¿vos sabés a qué hora abre el boliche?  
*expected:* hey, do you know what time the club/disco opens?  
before: Hey, do you know what time the bar opens?  /  Hey, do you know what time the club opens?  
after: Hey, do you know what time the nightclub opens?

**r06>ar-EG** · friendly  
Che, ¿vos sabés a qué hora abre el boliche?  
*expected:* hey, do you know what time the club/disco opens?  
before: هاي يا شي، تعرف البوليكي بيفتح امتى؟  /  يا Che، انت عارف البوليه بيفتح امتى؟  
after: يا عم، انت عارف الديسكو بيفتح امتى؟

**r07>en** · general  
Metí la pata en la reunión y ahora mi jefe no me habla.  
*expected:* I messed up / put my foot in it at the meeting; my boss isn't speaking to me  
before: I put one's foot in it at the meeting, and now my boss isn't talking to me.  /  I put one's foot in it at the meeting, and now my boss won't talk to me.  
after: I messed up at the meeting, and now my boss isn't talking to me.

**r07>ar** · general  
Metí la pata en la reunión y ahora mi jefe no me habla.  
*expected:* I messed up / put my foot in it at the meeting; my boss isn't speaking to me  
before: ارتكبت خطأً محرجًا في الاجتماع، ودلوقتي مديري مش بيكلمني.  
after: ارتكبتُ خطأً محرجًا في الاجتماع، والآن مديري لا يتحدث معي.

**r07>ar-EG** · general  
Metí la pata en la reunión y ahora mi jefe no me habla.  
*expected:* I messed up / put my foot in it at the meeting; my boss isn't speaking to me  
before: أنا ارتكبت خطأً محرجًا في الاجتماع ودلوقتي مديري مش بيكلمني.  /  ارتكب خطأً محرجًا في الاجتماع ودلوقتي مديري مش بيتكلم معايا.  
after: غلطت غلطة في الاجتماع ومديري مش بيكلمني خلاص.

**r08>en** · general  
El piso cuesta un ojo de la cara, pero está en pleno centro.  
*expected:* the flat/apartment costs an arm and a leg / a fortune, but it's right in the centre  
before: The apartment costs an arm and a leg, but it's right in the heart of the city.  /  The apartment costs an arm and a leg, but it's right in the city center.  
after: The flat costs an arm and a leg, but it's right in the city center.

**r08>ar** · general  
El piso cuesta un ojo de la cara, pero está en pleno centro.  
*expected:* the flat/apartment costs an arm and a leg / a fortune, but it's right in the centre  
before: الشقة تكلف ثروة، لكنها في وسط المدينة تمامًا.  /  الشقة تكلف ثروة، لكنها في وسط المدينة.  
after: الشقة باهظة الثمن، لكنها في وسط المدينة.

**r09>en** · friendly  
Ese examen fue pan comido.  
*expected:* that exam was a piece of cake / very easy  
before: That exam was a piece of cake.  
after: That exam was a piece of cake.

**r09>ar-EG** · friendly  
Ese examen fue pan comido.  
*expected:* that exam was a piece of cake / very easy  
before: الامتحان ده كان سهل جدًا.  
after: الامتحان ده كان سهل خالص.

**r10>en** · friendly  
Ponte las pilas, que el plazo termina el viernes.  
*expected:* get your act together / get moving, the deadline is Friday  
before: Get one's act together, the deadline's on Friday.  /  Get one's act together, the deadline's Friday.  
after: Get your act together, the deadline's Friday.

**r10>ar-EG** · friendly  
Ponte las pilas, que el plazo termina el viernes.  
*expected:* get your act together / get moving, the deadline is Friday  
before: شد حيلك، الميعاد بيخلص يوم الجمعة.  /  شد حيلك، الأجل بيخلص يوم الجمعة.  
after: شد حيلك، الميعاد بيخلص يوم الجمعة.

**r11>en** · general  
No hay mal que por bien no venga.  
*expected:* every cloud has a silver lining / رب ضارة نافعة  
before: every cloud has a silver lining.  
after: Every cloud has a silver lining.

**r11>ar** · general  
No hay mal que por bien no venga.  
*expected:* every cloud has a silver lining / رب ضارة نافعة  
before: رب ضارة نافعة.  
after: رب ضارة نافعة.

**r12>en** · formal  
Le agradecería que me enviara el contrato firmado a la mayor brevedad.  
*expected:* I would be grateful if you sent me the signed contract as soon as possible; formal (حضرتك in EG)  
before: I would be grateful if you could send me the signed contract as soon as possible.  
after: I would be grateful if you could send me the signed contract as soon as possible.

**r12>ar** · formal  
Le agradecería que me enviara el contrato firmado a la mayor brevedad.  
*expected:* I would be grateful if you sent me the signed contract as soon as possible; formal (حضرتك in EG)  
before: أرجو منك إرسال العقد الموقّع في أقرب وقت ممكن.  /  أرجو منك أن تُرسل إليّ العقد الموقّع في أقرب وقت ممكن.  
after: أرجو من سيادتكم إرسال العقد الموقّع في أقرب وقت ممكن.

**r12>ar-EG** · formal  
Le agradecería que me enviara el contrato firmado a la mayor brevedad.  
*expected:* I would be grateful if you sent me the signed contract as soon as possible; formal (حضرتك in EG)  
before: هشكرك لو بعتلي العقد الموقع في أقرب وقت ممكن.  /  أرجو إنك تبعتلي العقد الموقع في أقرب وقت ممكن.  
after: أرجو إنك تبعتلي العقد الموقع في أقرب وقت.

**r13>en** · business  
Estimado Sr. García: Le adjunto el presupuesto que nos solicitó. Quedamos a su disposición para cualquier consulta.  
*expected:* Dear Mr García, attached is the quote you requested. We remain at your disposal for any questions.  
before: Dear Mr. García: Enclosed please find the budget you requested. We remain at your disposal for any inquiries.  
after: Dear Mr. García,

Enclosed please find the budget you requested. We remain at your disposal for any inquiries.

**r13>ar** · business  
Estimado Sr. García: Le adjunto el presupuesto que nos solicitó. Quedamos a su disposición para cualquier consulta.  
*expected:* Dear Mr García, attached is the quote you requested. We remain at your disposal for any questions.  
before: أيها السيد غارسيا المحترم، أرفق لك الميزانية التي طلبتها منا. ونحن على أتم استعداد للرد على أي استفسارات من حضرتك.  /  عزيزي السيد غارسيا: أرفق لحضرتك الميزانية التي طلبتها منا. ونحن متاحون لخدمتك لأي استفسار.  
after: عزيزي السيد غارسيا: أرفق لحضرتك الميزانية التي طلبتها منا، ونحن متاحون لخدمتك لأي استفسار.

**r14>en** · political  
El Gobierno aprobó ayer un real decreto que la oposición tachó de electoralista.  
*expected:* the Government approved a royal decree yesterday which the opposition branded electioneering  
before: The Government approved a royal decree yesterday, which the opposition characterized as electoralistic.  /  The Government approved yesterday a royal decree that the opposition characterized as electoralistic.  
after: The Government approved yesterday a royal decree that the opposition characterized as electioneering.

**r14>ar** · political  
El Gobierno aprobó ayer un real decreto que la oposición tachó de electoralista.  
*expected:* the Government approved a royal decree yesterday which the opposition branded electioneering  
before: وافقت الحكومة أمس على مرسوم ملكي وصفه المعارضون بأنه انتخابوي.  
after: وافقت الحكومة أمس على مرسوم ملكي وصفه المعارضون بأنه ذو أهداف انتخابية.

**r15>en** · political  
El Congreso rechazó la iniciativa del Ejecutivo por un estrecho margen.  
*expected:* Congress rejected the executive's bill/initiative by a narrow margin  
before: Congress rejected the Executive's initiative by a narrow margin.  
after: Congress rejected the Executive's initiative by a narrow margin.

**r15>ar** · political  
El Congreso rechazó la iniciativa del Ejecutivo por un estrecho margen.  
*expected:* Congress rejected the executive's bill/initiative by a narrow margin  
before: رفض الكونغرس مبادرة السلطة التنفيذية بفارق ضئيل.  
after: رفض الكونغرس مبادرة السلطة التنفيذية بفارق ضئيل.

**r16>en** · political  
La moción de censura no prosperó por falta de apoyos.  
*expected:* the no-confidence motion failed for lack of support  
before: The no-confidence motion failed due to a lack of support.  
after: The no-confidence motion failed to gain approval due to insufficient support.

**r16>ar** · political  
La moción de censura no prosperó por falta de apoyos.  
*expected:* the no-confidence motion failed for lack of support  
before: لم تنجح اقتراح حجب الثقة بسبب نقص الدعم.  
after: اقتراح بحجب الثقة لم ينجح لعدم توفر الأصوات الداعمة.

**r17>en** · medical  
La paciente presenta cefalea intensa y fiebre desde hace tres días.  
*expected:* the (female) patient has had a severe headache and fever for three days  
before: The patient exhibits severe headache and fever for three days.  
after: The patient exhibits severe headache and fever for three days.

**r17>ar** · medical  
La paciente presenta cefalea intensa y fiebre desde hace tres días.  
*expected:* the (female) patient has had a severe headache and fever for three days  
before: المريضة تعاني من صداع شديد وحمى منذ ثلاثة أيام.  /  تعاني المريضة من صداع شديد وحمى منذ ثلاثة أيام.  
after: تعاني المريضة من صداع شديد وحمى منذ ثلاثة أيام.

**r18>en** · legal  
El arrendatario deberá abonar la fianza antes de la firma del contrato.  
*expected:* the tenant/lessee must pay the deposit before signing the contract  
before: The tenant shall pay the security deposit prior to the execution of the lease agreement.  /  The tenant shall pay the security deposit prior to the execution of the contract.  
after: The tenant shall pay the security deposit prior to the execution of the contract.

**r18>ar** · legal  
El arrendatario deberá abonar la fianza antes de la firma del contrato.  
*expected:* the tenant/lessee must pay the deposit before signing the contract  
before: على المستأجر أن يدفع الكفالة قبل توقيع العقد.  /  يتعين على المستأجر سداد الكفالة قبل توقيع العقد.  
after: يتعين على المستأجر سداد الكفالة قبل توقيع العقد.

**r19>en** · technical  
Reinicia el router y comprueba que el cable de red esté bien conectado.  
*expected:* restart the router and check the network cable is properly connected  
before: Restart the router and verify that the network cable is properly connected.  
after: Restart the router and verify that the network cable is properly connected.

**r19>ar** · technical  
Reinicia el router y comprueba que el cable de red esté bien conectado.  
*expected:* restart the router and check the network cable is properly connected  
before: أعِد تشغيل الراوتر وتحقّق من أن كابل الشبكة متصل بشكل صحيح.  /  أعد تشغيل الراوتر وتحقق من أن كابل الشبكة متصل بشكل صحيح.  
after: أعِد تشغيل الراوتر وتحقَّق من أن كابل الشبكة متصل بشكل سليم.

**r20>en** · general  
Está muy cansada; trabajó doce horas seguidas.  
*expected:* SHE is very tired; she worked twelve hours straight (feminine in Arabic)  
before: She's really wiped out; she worked twelve straight hours.  /  She's extremely tired; she worked twelve straight hours.  
after: She's very tired; she worked twelve straight hours.

**r20>ar** · general  
Está muy cansada; trabajó doce horas seguidas.  
*expected:* SHE is very tired; she worked twelve hours straight (feminine in Arabic)  
before: هي متعبة جدًا؛ لقد اشتغلت اثنتي عشرة ساعة متواصلة.  /  هي متعبة جدًا؛ إذ إنها عملت اثنتي عشرة ساعة متواصلة.  
after: هي متعبة جدًا؛ إذ إنها عملت اثنتي عشرة ساعة متواصلة.

**r20>ar-EG** · general  
Está muy cansada; trabajó doce horas seguidas.  
*expected:* SHE is very tired; she worked twelve hours straight (feminine in Arabic)  
before: مرهقة جداً، لأنها اشتغلت اثنا عشر ساعة متواصلة.  /  هي تعبانة جدا؛ اشتغلت اتناشر ساعة ورا بعض.  
after: هي متعبة جدا، عملت اثنتاشر ساعة ورا بعض.

**r21>en** · general · context: Estamos hablando de la comida que preparó mi abuela.  
Está muy rico.  
*expected:* it's delicious (not 'he is rich')  
before: It's really delicious.  /  It's absolutely delicious.  
after: It's really delicious.

**r21>ar-EG** · general · context: Estamos hablando de la comida que preparó mi abuela.  
Está muy rico.  
*expected:* it's delicious (not 'he is rich')  
before: هي حلوة أوي  /  ده اكلة حلوة جدا.  
after: ده طعمه حلو أوي.

**r22>en** · general  
Se me olvidó la billetera en el carro.  
*expected:* I left my wallet in the car  
before: I forgot my wallet in the car.  
after: I left my wallet in the car.

**r22>ar-EG** · general  
Se me olvidó la billetera en el carro.  
*expected:* I left my wallet in the car  
before: أنا نسيت المحفظة في العربية.  /  نسيت محفظتي في العربية.  
after: نسيت محفظتي في العربية.

**r23>en** · friendly  
Coge el móvil y llámame cuando llegues, ¿vale?  
*expected:* take your phone and call me when you get there, OK?  
before: Grab your phone and call me when you get there, okay?  
after: Grab your phone and call me when you get there, okay?

**r23>ar-EG** · friendly  
Coge el móvil y llámame cuando llegues, ¿vale?  
*expected:* take your phone and call me when you get there, OK?  
before: شيل الموبايل و اتصل بيا لما توصل، ماشي؟  /  خدي موبايلك وكلميني لما توصلي، ماشي؟  
after: خد الموبايل وكلمني لما توصل، ماشي؟

**r24>en** · general  
Le dije que no viniera, pero vino de todas formas.  
*expected:* I told him/her not to come, but he/she came anyway (I told; he came)  
before: I told you not to come, but you still came anyway.  
after: I told him not to come, but he came anyway.

**r24>ar** · general  
Le dije que no viniera, pero vino de todas formas.  
*expected:* I told him/her not to come, but he/she came anyway (I told; he came)  
before: قلت لك ما تيجي، بس جيت على كل حال.  /  قلتُ لكَ إنْ لا تأتِ، لكنكَ جِئتَ على أيِّ حالٍ.  
after: قلتُ له إن لا يأتِ، لكنه جاء على أي حال.

**r25>en** · general  
Me lo dio ella, no él.  
*expected:* SHE gave it to me, not him  
before: She gave it to me, not him.  
after: She gave it to me, not him.

**r25>ar-EG** · general  
Me lo dio ella, no él.  
*expected:* SHE gave it to me, not him  
before: ديه هي اللي ادتهولي، مش هو.  /  هي اللي ادتهولي، مش هو.  
after: هي اللي ادتهولي، مش هو.

**r26>en** · general  
Llueve a cántaros; mejor quedémonos en casa.  
*expected:* it's pouring; we'd better stay home  
before: It's pouring; we'd better stay home.  
after: It's pouring; we'd better stay home.

**r26>ar-EG** · general  
Llueve a cántaros; mejor quedémonos en casa.  
*expected:* it's pouring; we'd better stay home  
before: مطر كتير، خلينا نقعد في البيت.  /  المطر بينزل زي الدش، أحسن نقعد في البيت.  
after: الدنيا بتمطر جامد، يبقى أحسن نفضل في البيت.

**r27>en** · friendly  
Tío, estás como una cabra.  
*expected:* dude, you're nuts/crazy (no goat)  
before: Dude, you're totally nuts.  
after: Dude, you're totally crazy.

**r27>ar-EG** · friendly  
Tío, estás como una cabra.  
*expected:* dude, you're nuts/crazy (no goat)  
before: إنت بقيت مجنون  /  يا ابن الكلب، انت مجنون.  
after: يا عم، انت مجنون.

**r28>en** · general  
Mi jefa no tiene pelos en la lengua.  
*expected:* my (female) boss doesn't mince her words / is very outspoken  
before: My boss doesn't mince words.  
after: My boss doesn't mince her words.

**r28>ar** · general  
Mi jefa no tiene pelos en la lengua.  
*expected:* my (female) boss doesn't mince her words / is very outspoken  
before: مديرتي لا تتحفظ عن قول الحقيقة.  
after: مديرتي صريحة جدًا لا تجامل.

**r29>en** · general  
Me importa un pepino lo que digan.  
*expected:* I couldn't care less what they say (no cucumber)  
before: I don't give a damn what they say.  
after: I couldn't care less what they say.

**r29>ar-EG** · general  
Me importa un pepino lo que digan.  
*expected:* I couldn't care less what they say (no cucumber)  
before: أنا مش فارقة معايا أوي اللي بيقولوه  /  مش مهتم برأي الناس.  
after: مش فارق معايا خالص.

**r30>en** · friendly  
¿Me echas una mano con la mudanza este sábado?  
*expected:* can you give me a hand with the move this Saturday?  
before: Can you give me a hand with the move this Saturday?  
after: Could you give me a hand with the move this Saturday?

**r30>ar-EG** · friendly  
¿Me echas una mano con la mudanza este sábado?  
*expected:* can you give me a hand with the move this Saturday?  
before: ممكن تساعدني في النقل يوم السبت ده؟  /  ممكن تساعدني في الشحن يوم السبت ده؟  
after: ممكن تساعدني في النقل يوم السبت ده؟

**r31>en** · general  
Ayer fuimos a cenar a un restaurante nuevo del barrio. La comida estaba buenísima, pero el servicio dejó mucho que desear: tardaron casi una hora en traernos los platos. Aun así, creo que volveremos.  
*expected:* yesterday we went to dinner at a new neighbourhood restaurant; food great but service left a lot to be desired: almost an hour to bring dishes; still, I think we'll go back  
before: Yesterday we went out for dinner at a new restaurant in the neighborhood. The food was absolutely fantastic, but the service left a lot to be desired—they took almost an hour to bring us our dishes. Even so, I think we'll go back.  /  Yesterday we went out for dinner at a new restaurant in the neighborhood. The food was absolutely delicious, but the service left a lot to be desired—they took almost an hour to bring us our dishes. Even so, I think we'll go back.  
after: Yesterday we went to dinner at a new restaurant in the neighborhood. The food was absolutely delicious, but the service left a lot to be desired: it took them almost an hour to bring us our dishes. Even so, I think we'll go back.

**r31>ar** · general  
Ayer fuimos a cenar a un restaurante nuevo del barrio. La comida estaba buenísima, pero el servicio dejó mucho que desear: tardaron casi una hora en traernos los platos. Aun así, creo que volveremos.  
*expected:* yesterday we went to dinner at a new neighbourhood restaurant; food great but service left a lot to be desired: almost an hour to bring dishes; still, I think we'll go back  
before: أمس رحنا نتعشى في مطعم جديد في الحي. الطعام كان لذيذًا جدًا، لكن الخدمة كانت مخيبة للآمال: استغرقوا قرابة ساعة عشان يجيبولنا الأطباق. ومع ذلك، أظن إننا هنرجع.  /  امبارح رحنا نتعشى في مطعم جديد في الحي. الأكل كان لذيذ جدًا، لكن الخدمة كانت مخيبة للآمال: استغرقوا قرابة ساعة عشان يجيبولنا الأطباق. ومع كده، أظن إننا هنرجع.  
after: أمس ذهبنا نتعشى في مطعم جديد في الحي. كان الطعام لذيذًا جدًا، لكن الخدمة كانت دون المستوى المطلوب: استغرقوا قرابة ساعة حتى يقدّموا لنا الأطباق. ومع ذلك، أظن أننا سنعود.

**r32>en** · general  
El vuelo IB3456 de Iberia sale de Madrid a las 7:45 y llega a El Cairo a las 13:20.  
*expected:* flight IB3456 leaves Madrid 7:45, arrives Cairo 13:20 — numbers exact  
before: Iberia Flight IB3456 departs Madrid at 7:45 and arrives in Cairo at 13:20.  
after: Iberia Flight IB3456 departs Madrid at 7:45 and arrives in Cairo at 13:20.

**r32>ar** · general  
El vuelo IB3456 de Iberia sale de Madrid a las 7:45 y llega a El Cairo a las 13:20.  
*expected:* flight IB3456 leaves Madrid 7:45, arrives Cairo 13:20 — numbers exact  
before: رحلة IB3456 التابعة لإيبيريا تنطلق من مدريد الساعة 7:45 وتصل إلى القاهرة الساعة 13:20.  /  رحلة IB3456 التابعة لشركة إيبيريا تنطلق من مدريد الساعة 7:45 وتصل إلى القاهرة الساعة 13:20.  
after: رحلة IB3456 التابعة لشركة إيبيريا تنطلق من مدريد الساعة 7:45 وتصل إلى القاهرة الساعة 13:20.

**r33>en** · general  
Estoy embarazada y muy emocionada.  
*expected:* I'm pregnant (not embarrassed) and very excited (feminine speaker)  
before: I'm pregnant and really excited.  
after: I'm pregnant and really excited.

**r33>ar** · general  
Estoy embarazada y muy emocionada.  
*expected:* I'm pregnant (not embarrassed) and very excited (feminine speaker)  
before: أنا حامل ومتحمسة جدًا.  
after: أنا حامل ومتحمسة جدًا.

**r34>en** · general  
Actualmente trabajo en una librería.  
*expected:* currently I work in a bookshop (not 'actually', not 'library')  
before: I'm currently working at a bookstore.  
after: I currently work at a bookstore.

**r34>ar** · general  
Actualmente trabajo en una librería.  
*expected:* currently I work in a bookshop (not 'actually', not 'library')  
before: حاليًا بأعمل في مكتبة.  /  حاليًا أعمل في مكتبة.  
after: حاليًا أعمل في مكتبة.

**r35>en** · friendly  
¿Qué onda? ¿Nos vemos al rato?  
*expected:* what's up? see you in a bit?  
before: What's up? See ya later?  
after: What's up? See you in a bit.

**r35>ar-EG** · friendly  
¿Qué onda? ¿Nos vemos al rato?  
*expected:* what's up? see you in a bit?  
before: هو إيه الحكاية؟ هنتقابل بعدين؟  /  إيه الحكاية؟ أشوفك بعدين؟  
after: إيه الأخبار؟ هنشوف بعض كمان شوية؟

**r36>en** · formal  
¿Podría indicarme dónde está la estación de tren más cercana?  
*expected:* could you tell me where the nearest train station is? (EG: حضرتك)  
before: Could you kindly inform me of the location of the nearest train station?  /  Could you kindly inform me of the location of the nearest railway station?  
after: Could you kindly inform me of the location of the nearest railway station?

**r36>ar-EG** · formal  
¿Podría indicarme dónde está la estación de tren más cercana?  
*expected:* could you tell me where the nearest train station is? (EG: حضرتك)  
before: ممكن تقولي ايه موقع أقرب محطة قطار؟  /  ممكن تقولي فين أقرب محطة قطار؟  
after: ممكن تقولي فين أقرب محطة قطار؟

**r37>en** · general  
Con ese comentario diste en el clavo.  
*expected:* you hit the nail on the head with that comment  
before: You hit the nail on the head with that comment.  
after: You hit the nail on the head with that comment.

**r37>ar** · general  
Con ese comentario diste en el clavo.  
*expected:* you hit the nail on the head with that comment  
before: أصاب كبد الحقيقة بذلك التعليق.  
after: أصبت كبد الحقيقة بذلك التعليق.

**r38>en** · general  
¿No te parece que deberíamos esperar un poco más?  
*expected:* don't you think we should wait a little longer?  
before: Don't you think we should wait a bit longer?  
after: Don't you think we should wait a bit longer?

**r38>ar** · general  
¿No te parece que deberíamos esperar un poco más?  
*expected:* don't you think we should wait a little longer?  
before: أَلا ترى أنه ينبغي لنا أن ننتظر قليلاً أكثر؟  /  أَلا ترى أنه ينبغي لنا أن ننتظر قليلًا أكثر؟  
after: أَلَا تَرَى أَنَّهُ يَنْبَغِي لَنَا أَنْ نَنْتَظِرَ قَلِيلًا أَكْثَرَ؟

**r39>en** · general  
Si hubiera sabido que venías, habría preparado algo de comer.  
*expected:* if I had known you were coming, I would have made something to eat  
before: If I'd known you were coming, I would've made some food.  
after: If I'd known you were coming, I would've made some food.

**r39>ar-EG** · general  
Si hubiera sabido que venías, habría preparado algo de comer.  
*expected:* if I had known you were coming, I would have made something to eat  
before: لو كنت عارف انك جاي، كنت اعدتلك شيء تاكله.  /  لو كنت عرفت انك جاي، كنت جهزتلك حاجة تاكلها.  
after: لو كنت عارف إنك جاي، كنت هجهزلك أكل.

**r40>en** · general  
Se me cayó el vaso y se rompió.  
*expected:* I dropped the glass and it broke  
before: I dropped the glass and it broke.  
after: I dropped the glass and it broke.

**r40>ar-EG** · general  
Se me cayó el vaso y se rompió.  
*expected:* I dropped the glass and it broke  
before: كاسي وقع واتكسر.  /  الكوباية وقعت من إيديا واتكسرت.  
after: الكوباية وقعت من إيدي واتكسرت.

**r41>ar-EG** · friendly  
Es muy gracioso.  
*expected:* دمه خفيف أوي  
after: ده دمه خفيف.

**r42>ar-EG** · friendly  
¿Qué tal? Te he echado de menos.  
*expected:* إزيك؟ وحشتني  
after: إزيك؟ وحشتني.

**r43>ar-EG** · friendly  
Siéntate, estás en tu casa.  
*expected:* اتفضل اقعد، البيت بيتك  
after: اتفضل اقعد، البيت بيتك.

**r44>ar-EG** · friendly  
No te preocupes, no pasa nada.  
*expected:* ولا يهمك، مفيش حاجة  
after: مفيش مشكلة.

**r44>en** · friendly  
No te preocupes, no pasa nada.  
*expected:* ولا يهمك، مفيش حاجة  
after: It's fine.

**r45>ar-EG** · general  
Este trabajo no vale la pena.  
*expected:* الشغلانة دي مش جايبة همها  
after: الشغل ده مش جايب همه.

## Round trips (translate into Spanish, then swap and translate back)

**en01** · en→es-419→en  
Break a leg tonight! You've got this.  
before: ¡Mucha suerte! Tú puedes. → Good luck! You've got this.  
after: ¡Mucha suerte! Tú puedes. → Good luck! You've got this.

**en02** · en→es-ES→en  
The minister's remarks were seen as a thinly veiled jab at the opposition.  
before: Los comentarios del ministro se consideraron un pullazo apenas disimulado contra la oposición. → The minister's remarks were regarded as a thinly veiled dig against the opposition.  
after: Los comentarios del ministro se consideraron un ataque apenas disimulado contra la oposición. → The minister's remarks were regarded as a thinly veiled assault on the opposition.

**en03** · en→es-419→en  
I'm running late, can you cover for me?  
before: Estoy llegando tarde, ¿puedes cubrirme? → I'm running late, can you step in for me?  
after: ¿Me cubres, que llego tarde? → Can you cover for me, I'm gonna be late?

**en04** · en→es-ES→en  
Please find attached the invoice for your records.  
before: Tenga a bien encontrar adjunta la factura para sus registros. → Please find the invoice attached for your records.  
after: Le adjunto la factura para su archivo. → I am attaching the invoice for your records.

**en05** · en→es-ES→en  
She saw the bank from the boat.  
before: Vio la orilla desde el barco. → She saw the shore from the boat.  
after: Vio la orilla desde el barco. → She saw the bank from the ship.

**en06** · en→es-ES→en  
That movie was sick, bro.  
before: Esa peli estaba flipante, tío. → That movie was insane, dude.  
after: Esa peli estaba flipante, tío. → That movie was amazing, mate.

**en07** · en→es-419→en  
We regret to inform you that your application has not been successful.  
before: Lamentamos informarle que su solicitud no ha sido aceptada. → We regret to inform you that your request has not been approved.  
after: Lamentamos informarle que su solicitud no ha sido aceptada. → We regret to inform you that your request has not been approved.

**en08** · en→es-419→en  
The bill passed the Senate but faces an uphill battle in the House.  
before: El proyecto de ley fue aprobado por el Senado, pero enfrenta una batalla cuesta arriba en la Cámara de Representantes. → The bill was approved by the Senate but faces a formidable challenge in the House of Representatives.  
after: El proyecto de ley fue aprobado por el Senado, pero enfrenta una batalla cuesta arriba en la Cámara de Representantes. → The bill was passed by the Senate but faces a formidable challenge in the House of Representatives.

**en09** · en→es-ES→en  
Can you grab the computer and drive me to the station?  
before: ¿Podrías coger el ordenador y llevarme a la estación? → Could you grab the computer and take me to the station?  
after: ¿Me coges el ordenador y me llevas a la estación? → Could you grab the computer and take me to the station?

**en10** · en→es-419→en  
Can you grab the computer and drive me to the station?  
before: ¿Podés agarrar la computadora y llevarme a la estación? → Can you grab the computer and take me to the station?  
after: ¿Podés agarrar la computadora y llevarme a la estación? → Can you grab the computer and take me to the station?

**en11** · en→es-ES→en  
It's raining cats and dogs out there.  
before: Llover a cántaros ahí fuera. → It's pouring like crazy out there.  
after: Pues llueve a cántaros ahí fuera. → It's pouring outside.

**en12** · en→es-419→en  
Let's touch base next week to iron out the details.  
before: Pongámonos en contacto la próxima semana para definir los detalles. → Let us contact each other next week to finalize the details.  
after: Pongámonos en contacto la próxima semana para definir los detalles. → Let us contact each other next week to finalize the details.

**en13** · en→es-ES→en  
The patient presented with acute shortness of breath.  
before: El paciente presentó disnea aguda. → The patient presented with acute dyspnea.  
after: El paciente presentó disnea aguda. → The patient presented with acute dyspnea.

**en14** · en→es-ES→en  
Your table is ready.  
before: Tu mesa está lista. → Your table's ready.  
after: Tu mesa está lista. → Your table is ready.

**en15** · en→es-ES→en  
Your table is ready.  
before: Tu tabla ya está lista. → Your table is ready.  
after: Tu tabla ya está lista. → Your table is ready.

**en16** · en→es-ES→en  
Can you send me the file?  
before: ¿Podría enviarme el archivo? → Could you please send me the file?  
after: ¿Podría enviarme el archivo? → Could you kindly forward the file to me?

**en17** · en→es-ES→en  
Can you send me the file?  
before: ¿Me mandas el archivo? → Send me the file?  
after: ¿Me mandas el archivo? → Can you send me the file?

**ar01** · ar→es-ES→ar  
أعربت الحكومة عن قلقها البالغ إزاء تصاعد أعمال العنف في المنطقة.  
before: El Gobierno ha expresado su profunda preocupación por el aumento de los actos de violencia en la región. → أعربت الحكومة عن قلقها العميق إزاء تصاعد أعمال العنف في المنطقة.  
after: El Gobierno ha expresado su profunda preocupación por el aumento de los actos de violencia en la región. → أعربت الحكومة عن قلقها العميق إزاء تصاعد أعمال العنف في المنطقة.

**ar02** · ar→es-419→ar  
يسرّنا دعوتكم لحضور حفل الافتتاح يوم الخميس المقبل.  
before: Nos complace invitarlo a asistir a la ceremonia de inauguración el próximo jueves. → يسرُّنا أن ندعوكم إلى حضور مراسم الافتتاح يوم الخميس القادم.  
after: Nos complace invitarlo a asistir a la ceremonia de inauguración el próximo jueves. → يسرنا أن ندعوكم إلى حضور مراسم الافتتاح يوم الخميس القادم.

**ar03** · ar→es-ES→ar  
الاستعدادات تجري على قدم وساق لاستقبال الوفد.  
before: Se están haciendo los preparativos a toda marcha para recibir a la delegación. → يجري التحضير على قدم وساق لاستقبال الوفد.  
after: Se están haciendo los preparativos a toda marcha para recibir a la delegación. → يجري التحضير على قدم وساق لاستقبال الوفد.

**ar04** · ar→es-419→ar  
بهذا القرار ضربت الشركة عصفورين بحجر واحد.  
before: Con esta decisión, la empresa logró obtener dos beneficios con una sola acción. → بهذا القرار، تمكّنت الشركة من تحقيق فائدتين عبر إجراء واحد.  
after: Con esta decisión, la empresa logró dos objetivos al mismo tiempo. → بهذا القرار، حققت الشركة هدفين في آنٍ واحد.

**ar05** · ar→es-ES→ar  
وبعد نقاش طويل، رُفعت الجلسة إلى الأسبوع القادم.  
before: Tras un largo debate, se levantó la sesión hasta la próxima semana. → بعد مناقشة مطولة، أُرجئت جلسة المناقشات إلى الأسبوع القادم.  
after: Tras un largo debate, se levantó la sesión hasta la próxima semana. → بعد نقاش مطوّل، أُرجئت جلسة المناقشة إلى الأسبوع القادم.

**eg01** · ar-EG→es-419→ar-EG  
إزيك يا صاحبي؟ عامل إيه؟ وحشتني والله.  
before: ¿Cómo estás? ¿Qué tal te va? Te he echado de menos. → ازيك؟ انت عامل ايه؟ وحشتني.  
after: ¿Cómo estás? ¿Qué tal? Te he echado de menos. → إزيك؟ إيه الأخبار؟ وحشتني.

**eg02** · ar-EG→es-419→ar-EG  
مش فاضي النهارده، خليها بكرة إن شاء الله.  
before: No tengo tiempo hoy; mañana, si Dios quiere. → مش عندي وقت النهاردة، بكرة إن شاء الله.  
after: No tengo tiempo hoy; que sea mañana, si Dios quiere. → مش فاضي النهاردة، يبقى بكرة إن شاء الله.

**eg03** · ar-EG→es-ES→ar-EG  
الواد ده دمه خفيف أوي.  
before: Este chico es muy gracioso. → الولد ده مضحك أوي.  
after: Es muy gracioso. → ده دمه خفيف.

**eg04** · ar-EG→es-ES→ar-EG  
هو انت بتهزر؟ الكلام ده مينفعش خالص.  
before: ¿estás de broma? No puede ser. → هههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههههه  
after: ¿Estás de broma? Eso no puede ser. → انت بتهزر؟ ده مش ممكن.

**eg05** · ar-EG→es-419→ar-EG  
الشغلانة دي مش جايبة همها.  
before: Eso no vale la pena. → دي مش هتستاهل  
after: No vale la pena. → مش جايب همه.

**eg06** · ar-EG→es-ES→ar-EG  
اتفضل اقعد، البيت بيتك.  
before: Siéntate. Estás en tu casa. → اتفضل اقعد، إنت في بيتك.  
after: Siéntate. Estás en tu casa. → اقعد. البيت بيتك.


## Distilled Fast model (1.8B), 2026-12-04

`finetune/lite/run_lite.sh`: Gemma 4 12B wrote 3,655 natural source sentences (Spanish from 9 regions,
US/UK English, MSA; 10 registers). The 7B (+ Egyptian adapter) translated 12,255 requests with the app's
exact prompts; 12,163 passed the output checks, 11 more were dropped for adding profanity. LoRA r=32 on
the bf16 1.8B, one epoch (760 steps, 55 min, 4 GB VRAM), merged, Q8_0 (same size as stock).
Results: `results/lite_final.json` (stock) vs `results/liteft_final.json` (distilled), same prompts.

Of 118 outputs, 11 are identical. Of the rest, about 30 are clearly better and about 12 worse.

Fixed: r06 en answered in Spanish → "Hey, you know what time the nightclub opens?"; r20 ar-EG "you"
for "she" → هي تعبانة; r13 dropped "Dear Mr. García" → kept; r27 "a complete freak" → "totally crazy";
r28 "Her boss is blunt" → "My boss doesn't mince their words"; r08/r11 literal idioms → "an arm and a
leg", "every cloud has a silver lining"; r22 wallet→bag fixed; r45, r42, rt:eg03/05/06 now idiomatic Egyptian.

Worse: r14 ar "the opposition praised it" (source: branded it electioneering); r21 ar-EG leaked the
background note into the translation; r36 ar-EG "محطة قطرية"; r41 ar-EG "ده حلو أوي" for "es muy
gracioso"; r05 dropped "no manches"; rt:ar04 forward leg invented "dos pájaros con una sola piedra".

Export gotcha: llama.cpp's HunYuan converter writes eos_token_id = 3, so the model never stops;
`export_lite.py` now resets it to 120020 from config.json.
