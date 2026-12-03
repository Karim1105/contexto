# Bake-off outputs

- **hymt3-7b**: avg 0.56s/case, 42.0 tok/s
- **hymt3-1.8b**: avg 0.21s/case, 104.5 tok/s
- **tgemma-4b**: avg 0.44s/case, 67.7 tok/s
- **hymt3-7b-ft**: avg 0.67s/case, 36.3 tok/s

## en01 · en→es-419 · friendly
**Source:** Break a leg tonight! You've got this.  
**Expect:** idiom → ¡Mucha suerte! / ¡Tú puedes! — never 'rómpete una pierna'
- `hymt3-7b`: ¡Mucho éxito esta noche! Tú puedes.
- `hymt3-1.8b`: ¡Buena suerte esta noche! ¡Lo lograrás!
- `tgemma-4b`: ¡Mucha suerte esta noche! Lo vas a conseguir.
- `hymt3-7b-ft`: ¡Que te vaya bien esta noche! Puedes con esto.

## en02 · en→es-ES · political
**Source:** The minister's remarks were seen as a thinly veiled jab at the opposition.  
**Expect:** 'pulla/dardo apenas velado/disimulado' contra la oposición
- `hymt3-7b`: Los comentarios del ministro se consideraron una pulla velada contra la oposición.
- `hymt3-1.8b`: Sus declaraciones fueron interpretadas como un ataque velado contra la oposición.
- `tgemma-4b`: Los comentarios del ministro fueron interpretados como un comentario velado dirigido a la oposición.
- `hymt3-7b-ft`: Los comentarios del ministro se interpretaron como una pulla velada contra la oposición.

## en03 · en→es-419 · friendly
**Source:** I'm running late, can you cover for me?  
**Expect:** voy tarde/se me hizo tarde; ¿me cubres?
- `hymt3-7b`: ¿Podés cubrirme? Llego tarde.
- `hymt3-1.8b`: Tengo retraso, ¿puedes cubrirme?
- `tgemma-4b`: Estoy llegando tarde, ¿podrías cubrir mi turno?
- `hymt3-7b-ft`: Estoy llegando tarde, ¿podés cubrirme?

## en04 · en→es-ES · business
**Source:** Please find attached the invoice for your records.  
**Expect:** Le adjunto la factura para su archivo/registro (usted)
- `hymt3-7b`: Tenga a bien encontrar adjunta la factura para su archivo.
- `hymt3-1.8b`: Se adjunta la factura para su conocimiento.
- `tgemma-4b`: Adjunto encontrará la factura para su referencia.
- `hymt3-7b-ft`: Tenga a bien encontrar adjunta la factura para sus registros.

## en05 · en→es-ES · general · ctx: We were on a river cruise.
**Source:** She saw the bank from the boat.  
**Expect:** orilla, not banco
- `hymt3-7b`: Vio la orilla desde el barco.
- `hymt3-1.8b`: Tu viste la orilla desde el barco.
- `tgemma-4b`: Ella vio el banco desde el barco.
- `hymt3-7b-ft`: Vio la orilla desde el barco.

## en06 · en→es-ES · friendly
**Source:** That movie was sick, bro.  
**Expect:** Spain slang: brutal/una pasada, tío
- `hymt3-7b`: Esa peli estaba flipante, tío.
- `hymt3-1.8b`: Ese cine fue genial, amigo.
- `tgemma-4b`: Esa película era increíble, tío.
- `hymt3-7b-ft`: Esa peli flipaba, tío.

## en07 · en→es-419 · formal
**Source:** We regret to inform you that your application has not been successful.  
**Expect:** Lamentamos informarle que su solicitud no ha sido aceptada/seleccionada
- `hymt3-7b`: Lamentamos informarle que su solicitud no ha sido aprobada.
- `hymt3-1.8b`: Lamentamos informarte que tu solicitud no ha sido aprobada.
- `tgemma-4b`: Lamentamos informarle que su solicitud no ha sido aprobada.
- `hymt3-7b-ft`: Lamentamos informarle que su solicitud no ha sido aceptada.

## en08 · en→es-419 · political
**Source:** The bill passed the Senate but faces an uphill battle in the House.  
**Expect:** proyecto de ley; Cámara (de Representantes); tarea cuesta arriba/difícil batalla — not 'factura'
- `hymt3-7b`: El proyecto de ley fue aprobado por el Senado, pero enfrenta una ardua batalla en la Cámara de Representantes.
- `hymt3-1.8b`: El proyecto de ley fue aprobado por el Senado, pero enfrenta una dura batalla en la Cámara de Representantes.
- `tgemma-4b`: La propuesta fue aprobada por el Senado, pero enfrenta un desafío considerable en la Cámara de Representantes.
- `hymt3-7b-ft`: El proyecto de ley fue aprobado por el Senado, pero enfrenta una tarea difícil en la Cámara de Representantes.

## en09 · en→es-ES · friendly
**Source:** Can you grab the computer and drive me to the station?  
**Expect:** Spain: coge el ordenador, llévame en coche
- `hymt3-7b`: ¿Me coges el ordenador y me llevas a la estación?
- `hymt3-1.8b`: ¿Puedes coger el ordenador y llevarme a la estación?
- `tgemma-4b`: ¿Podrías coger la computadora y llevarme a la estación?
- `hymt3-7b-ft`: ¿Podrías coger el ordenador y llevarme a la estación?

## en10 · en→es-419 · friendly
**Source:** Can you grab the computer and drive me to the station?  
**Expect:** LatAm: agarra/toma la computadora, llévame (no 'coger')
- `hymt3-7b`: ¿Podés agarrar la computadora y llevarme a la estación?
- `hymt3-1.8b`: ¿Puedes agarrar la computadora y llevarme a la estación?
- `tgemma-4b`: ¿Podrías tomar el ordenador y llevarme a la estación?
- `hymt3-7b-ft`: ¿Podrías agarrar la computadora y llevarme a la estación?

## en11 · en→es-ES · friendly
**Source:** It's raining cats and dogs out there.  
**Expect:** llueve a cántaros/a mares
- `hymt3-7b`: Está lloviendo a cántaros ahí fuera.
- `hymt3-1.8b`: Está lloviendo a cántaros ahí fuera.
- `tgemma-4b`: Está lloviendo a cántaros afuera.
- `hymt3-7b-ft`: Está lloviendo a cántaros ahí fuera.

## en12 · en→es-419 · business
**Source:** Let's touch base next week to iron out the details.  
**Expect:** hablemos/pongámonos en contacto la próxima semana para afinar/pulir los detalles
- `hymt3-7b`: Propongo coordinarnos la próxima semana para definir los detalles.
- `hymt3-1.8b`: Se comunica contigo la próxima semana para aclarar los detalles.
- `tgemma-4b`: Hablemos la semana que viene para aclarar los detalles.
- `hymt3-7b-ft`: Propongamos coordinarnos la próxima semana para definir los detalles.

## en13 · en→es-ES · medical
**Source:** The patient presented with acute shortness of breath.  
**Expect:** El paciente presentó disnea aguda / dificultad respiratoria aguda
- `hymt3-7b`: El paciente presentó disnea aguda.
- `hymt3-1.8b`: Tu presentó dificultad respiratoria aguda.
- `tgemma-4b`: El paciente presentaba dificultad para respirar repentina.
- `hymt3-7b-ft`: El paciente presentó disnea aguda.

## en14 · en→es-ES · general · ctx: A waiter speaking to a customer in a restaurant.
**Source:** Your table is ready.  
**Expect:** Su mesa está lista
- `hymt3-7b`: Tu mesa está lista.
- `hymt3-1.8b`: Tu mesa está lista.
- `tgemma-4b`: Su mesa está lista.
- `hymt3-7b-ft`: Tu mesa está lista.

## en15 · en→es-ES · general · ctx: A data analyst talking to a manager about a quarterly report.
**Source:** Your table is ready.  
**Expect:** Su tabla está lista (tabla, not mesa)
- `hymt3-7b`: Tu tabla ya está lista.
- `hymt3-1.8b`: Tu tabla ya está lista.
- `tgemma-4b`: Su tabla está lista.
- `hymt3-7b-ft`: Tu tabla está lista.

## en16 · en→es-ES · formal
**Source:** Can you send me the file?  
**Expect:** ¿Podría enviarme el archivo? (usted, conditional)
- `hymt3-7b`: ¿Podría enviarme el archivo?
- `hymt3-1.8b`: ¿Podría enviarme el archivo?
- `tgemma-4b`: ¿Podría enviarme el archivo?
- `hymt3-7b-ft`: ¿Podría enviarme el archivo?

## en17 · en→es-ES · friendly
**Source:** Can you send me the file?  
**Expect:** ¿Me pasas/mandas el archivo? (tú)
- `hymt3-7b`: ¿Me mandas el archivo?
- `hymt3-1.8b`: ¿Puedes enviarme el archivo?
- `tgemma-4b`: ¿Podrías enviarme el archivo?
- `hymt3-7b-ft`: ¿Me envías el archivo?

## ar01 · ar→es-ES · political
**Source:** أعربت الحكومة عن قلقها البالغ إزاء تصاعد أعمال العنف في المنطقة.  
**Expect:** El Gobierno expresó su profunda preocupación por la escalada de violencia en la región
- `hymt3-7b`: El Gobierno ha expresado su profunda preocupación ante el aumento de los actos de violencia en la región.
- `hymt3-1.8b`: La administración expresó su profunda preocupación por el aumento de actos violentos en la región.
- `tgemma-4b`: The government expressed its deep concern about the escalating violence in the region.
- `hymt3-7b-ft`: El Gobierno ha expresado su profunda preocupación por el aumento de los actos de violencia en la región.

## ar02 · ar→es-419 · formal
**Source:** يسرّنا دعوتكم لحضور حفل الافتتاح يوم الخميس المقبل.  
**Expect:** Nos complace invitarle(s) a la ceremonia de inauguración el próximo jueves
- `hymt3-7b`: Nos complace invitarlo a asistir a la ceremonia de inauguración el próximo jueves.
- `hymt3-1.8b`: Tuvimos el gusto de invitarte a asistir al evento de inauguración el próximo jueves.
- `tgemma-4b`: We are pleased to invite you to attend the opening ceremony next Thursday.
- `hymt3-7b-ft`: Nos complace invitarlo a asistir al acto de inauguración el próximo jueves.

## ar03 · ar→es-ES · general
**Source:** الاستعدادات تجري على قدم وساق لاستقبال الوفد.  
**Expect:** idiom → a toda marcha / a pleno ritmo — not 'pie y pierna'
- `hymt3-7b`: Los preparativos van a toda máquina para recibir a la delegación.
- `hymt3-1.8b`: Se están haciendo preparativos a toda velocidad para recibir al grupo.
- `tgemma-4b`: Las preparaciones están en marcha para recibir a la delegación.
- `hymt3-7b-ft`: Se están haciendo los preparativos a toda pastilla para recibir al grupo.

## ar04 · ar→es-419 · business
**Source:** بهذا القرار ضربت الشركة عصفورين بحجر واحد.  
**Expect:** mató dos pájaros de un tiro
- `hymt3-7b`: Con esta decisión, la empresa logró dos objetivos al mismo tiempo.
- `hymt3-1.8b`: Con esta decisión, la empresa ha logrado dos objetivos con una sola acción.
- `tgemma-4b`: With this decision, the company achieved two goals simultaneously.
- `hymt3-7b-ft`: Con esta decisión, la empresa logró dos objetivos al mismo tiempo.

## ar05 · ar→es-ES · political
**Source:** وبعد نقاش طويل، رُفعت الجلسة إلى الأسبوع القادم.  
**Expect:** se levantó/aplazó la sesión hasta la próxima semana
- `hymt3-7b`: Tras un largo debate, la sesión se aplazó hasta la próxima semana.
- `hymt3-1.8b`: Tras un largo debate, la sesión se traslada al próximo semana.
- `tgemma-4b`: After a lengthy discussion, the meeting was adjourned until next week.
- `hymt3-7b-ft`: Tras un largo debate, la sesión se aplazó hasta la próxima semana.

## eg01 · ar-EG→es-419 · friendly
**Source:** إزيك يا صاحبي؟ عامل إيه؟ وحشتني والله.  
**Expect:** ¿Qué onda/Qué tal, amigo? ¿Cómo estás? Te extrañé un montón, en serio
- `hymt3-7b`: ¿Qué onda, amigo? ¿Qué tal? Me diste ganas de verte, la verdad.
- `hymt3-1.8b`: ¿Cómo estás, amigo? ¿Qué tal? Me molestaste, por Dios.
- `tgemma-4b`: Hey mate, how are you? What's up? I really miss you.
- `hymt3-7b-ft`: ¿Cómo estás? ¿Qué tal? Te extrañé.

## eg02 · ar-EG→es-419 · friendly
**Source:** مش فاضي النهارده، خليها بكرة إن شاء الله.  
**Expect:** Hoy no puedo/no tengo tiempo, dejémoslo para mañana, si Dios quiere/ojalá
- `hymt3-7b`: Hoy no tengo tiempo libre, quédate para mañana, si Dios quiere.
- `hymt3-1.8b`: Hoy no tengo ganas, mañana será si Dios quiere.
- `tgemma-4b`: I don't have time today, let's do it tomorrow, if possible.
- `hymt3-7b-ft`: No tengo tiempo hoy. Quizá mañana.

## eg03 · ar-EG→es-ES · friendly
**Source:** الواد ده دمه خفيف أوي.  
**Expect:** Este chaval es muy gracioso/salado — not 'sangre ligera'
- `hymt3-7b`: El tío este está muy alegre.
- `hymt3-1.8b`: Tu sangre es muy ligera.
- `tgemma-4b`: This guy is incredibly laid-back.
- `hymt3-7b-ft`: Es un tipo muy alegre.

## eg04 · ar-EG→es-ES · friendly
**Source:** هو انت بتهزر؟ الكلام ده مينفعش خالص.  
**Expect:** ¿Estás de broma? Eso no puede ser / no vale para nada
- `hymt3-7b`: ¿Que te tomas el pelo? Eso no vale ni de coña.
- `hymt3-1.8b`: ¿Estás de broma? Eso no puede ser.
- `tgemma-4b`: ¿Estás bromeando? Esto no es posible en absoluto.
- `hymt3-7b-ft`: ¿Estás de coña? Eso no puede ser.

## eg05 · ar-EG→es-419 · friendly
**Source:** الشغلانة دي مش جايبة همها.  
**Expect:** Este trabajo no vale la pena / no compensa
- `hymt3-7b`: Esta tarea no le está causando preocupación.
- `hymt3-1.8b`: La tarea no viene con ganas de trabajar.
- `tgemma-4b`: This situation is causing me a lot of stress.
- `hymt3-7b-ft`: Este trabajo no le causa ningún problema.

## eg06 · ar-EG→es-ES · friendly
**Source:** اتفضل اقعد، البيت بيتك.  
**Expect:** Siéntate, estás en tu casa
- `hymt3-7b`: Ponte cómodo, esta casa es tuya.
- `hymt3-1.8b`: ¡Ven, siéntate, el casa es tu casa!
- `tgemma-4b`: Please, have a seat. This is your home.
- `hymt3-7b-ft`: Ponte cómodo, es tu casa.

## es01 · es→en · friendly
**Source:** Me tomó el pelo con lo del examen.  
**Expect:** He was pulling my leg about the exam
- `hymt3-7b`: They played a prank on me about the exam.
- `hymt3-1.8b`: I took you off your ass about that exam.
- `tgemma-4b`: They really messed with me about the exam.
- `hymt3-7b-ft`: They played me for a fool with that exam thing.

## es02 · es→en · political
**Source:** El Gobierno ha aprobado in extremis el decreto pese a la oposición de sus socios.  
**Expect:** at the last minute / at the eleventh hour; coalition partners
- `hymt3-7b`: The Government has last-minute approved the decree despite opposition from its partners.
- `hymt3-1.8b`: Despite opposition from its partners, the Government has narrowly approved the decree.
- `tgemma-4b`: The government has approved the decree at the last minute, despite opposition from its partners.
- `hymt3-7b-ft`: The Government has approved the decree at the last moment despite opposition from its partners.

## es03 · es→en · friendly
**Source:** ¡Qué guay! Nos vemos el finde.  
**Expect:** So cool! See you this weekend
- `hymt3-7b`: Awesome! See you this weekend.
- `hymt3-1.8b`: That's awesome! See you this weekend!
- `tgemma-4b`: That's great! See you this weekend.
- `hymt3-7b-ft`: Awesome! See you this weekend.

## es04 · es→en · general
**Source:** No hay mal que por bien no venga.  
**Expect:** Every cloud has a silver lining
- `hymt3-7b`: Every misfortune has its good side.
- `hymt3-1.8b`: Just as good things come from doing good, so too does evil have its own way of showing up.
- `tgemma-4b`: Every cloud has a silver lining.
- `hymt3-7b-ft`: Every cloud has a silver lining.

## es05 · es→ar · formal
**Source:** Estimado señor, le agradecería que me enviara la documentación a la mayor brevedad.  
**Expect:** MSA formal: السيد المحترم، أكون ممتنًا لو تفضلتم بإرسال الوثائق في أقرب وقت ممكن
- `hymt3-7b`: يا سيدي المحترم، أرجو منك إرسال المستندات في أقرب وقت ممكن.
- `hymt3-1.8b`: أصحابي الكرام، أرجو منكم إرسال المستندات إلى أبعد حد ممكن في أقرب وقت ممكن.
- `tgemma-4b`: عزيزي السيد، سأكون ممتنًا لو أرسلت لي الوثائق في أقرب وقت ممكن.
- `hymt3-7b-ft`: يا سيدي الكريم، أرجو من سيادتكم إرسال المستندات في أقرب وقت ممكن.

## es06 · es→ar · political
**Source:** La oposición acusó al Ejecutivo de dar largas a la reforma.  
**Expect:** اتهمت المعارضة الحكومة بالمماطلة في الإصلاح
- `hymt3-7b`: اتهمت المعارضة السلطة التنفيذية بإطالة أمد إصلاح القانون.
- `hymt3-1.8b`: الأحزاب المعارضة اتهمت الحكومة بإطالة الأمد في إجراء الإصلاح.
- `tgemma-4b`: The opposition accused the executive of delaying the reform.
- `hymt3-7b-ft`: اتهمت المعارضة السلطة التنفيذية بإطالة أمد إصلاح القانون.

## es07 · es→ar-EG · friendly
**Source:** Oye, ¿te apetece tomar algo después del curro?  
**Expect:** Egyptian: بقولك، تحب نشرب حاجة بعد الشغل؟
- `hymt3-7b`: يا عم، تحب نشرب حاجة بعد الشغل؟
- `hymt3-1.8b`: يا عم، هتحب تشرب حاجة بعد الشغل؟
- `tgemma-4b`: يا صاحبي، إيه رأيك نطلب حاجة بعد الشغل؟
- `hymt3-7b-ft`: تحب نخرج ونشرب حاجة بعد الشغل؟

## es08 · es→ar-EG · friendly
**Source:** Estoy hecho polvo, me voy a la cama.  
**Expect:** Egyptian: أنا هلكان/مهدود خالص، هروح أنام
- `hymt3-7b`: أنا مهدود خالص، رايح أنام.
- `hymt3-1.8b`: أنا مرمي، هاخد نومة
- `tgemma-4b`: أنا تعبت جداً، أنا رايح أنام.
- `hymt3-7b-ft`: أنا مهدود، أنا رايح أنام.
