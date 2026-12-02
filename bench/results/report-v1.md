# Bake-off outputs

- **hymt3-7b**: avg 1.17s/case, 41.9 tok/s
- **hymt3-1.8b**: avg 0.22s/case, 104.5 tok/s
- **tgemma-4b**: avg 0.44s/case, 67.7 tok/s

## en01 · en→es-419 · friendly
**Source:** Break a leg tonight! You've got this.  
**Expect:** idiom → ¡Mucha suerte! / ¡Tú puedes! — never 'rómpete una pierna'
- `hymt3-7b`: ¡Que les vaya súper bien esta noche! ¡Ustedes pueden con esto!
- `hymt3-1.8b`: ¡Buena suerte esta noche! ¡Lo lograrás!
- `tgemma-4b`: ¡Mucha suerte esta noche! Lo vas a conseguir.

## en02 · en→es-ES · political
**Source:** The minister's remarks were seen as a thinly veiled jab at the opposition.  
**Expect:** 'pulla/dardo apenas velado/disimulado' contra la oposición
- `hymt3-7b`: Las declaraciones del ministro se interpretaron como una pulla velada contra la oposición.
- `hymt3-1.8b`: Las declaraciones del ministro fueron interpretadas como un ataque velado contra la oposición.
- `tgemma-4b`: Los comentarios del ministro fueron interpretados como un comentario velado dirigido a la oposición.

## en03 · en→es-419 · friendly
**Source:** I'm running late, can you cover for me?  
**Expect:** voy tarde/se me hizo tarde; ¿me cubres?
- `hymt3-7b`: Oye, llego tarde, ¿me cubren ustedes?
- `hymt3-1.8b`: Estoy llegando tarde, ¿me cubres?
- `tgemma-4b`: Estoy llegando tarde, ¿podrías cubrir mi turno?

## en04 · en→es-ES · business
**Source:** Please find attached the invoice for your records.  
**Expect:** Le adjunto la factura para su archivo/registro (usted)
- `hymt3-7b`: Os adjunto la factura para vuestros registros.
- `hymt3-1.8b`: Por favor, encontrará adjunta la factura para su información.
- `tgemma-4b`: Adjunto encontrará la factura para su referencia.

## en05 · en→es-ES · general · ctx: We were on a river cruise.
**Source:** She saw the bank from the boat.  
**Expect:** orilla, not banco
- `hymt3-7b`: Ella vio la orilla desde el barco.
- `hymt3-1.8b`: Vio la orilla desde el barco.
- `tgemma-4b`: Ella vio el banco desde el barco.

## en06 · en→es-ES · friendly
**Source:** That movie was sick, bro.  
**Expect:** Spain slang: brutal/una pasada, tío
- `hymt3-7b`: Esa peli estaba flipante, colegas.
- `hymt3-1.8b`: Ese cine fue genial, hermano.
- `tgemma-4b`: Esa película era increíble, tío.

## en07 · en→es-419 · formal
**Source:** We regret to inform you that your application has not been successful.  
**Expect:** Lamentamos informarle que su solicitud no ha sido aceptada/seleccionada
- `hymt3-7b`: Lamentamos informarles que su solicitud no ha sido aprobada.
- `hymt3-1.8b`: Lamentamos informarles que su solicitud no ha sido aprobada.
- `tgemma-4b`: Lamentamos informarle que su solicitud no ha sido aprobada.

## en08 · en→es-419 · political
**Source:** The bill passed the Senate but faces an uphill battle in the House.  
**Expect:** proyecto de ley; Cámara (de Representantes); tarea cuesta arriba/difícil batalla — not 'factura'
- `hymt3-7b`: El proyecto de ley fue aprobado por el Senado, pero enfrenta una ardua batalla en la Cámara de Representantes.
- `hymt3-1.8b`: El proyecto de ley fue aprobado en el Senado, pero enfrenta un difícil desafío en la Cámara de Diputados.
- `tgemma-4b`: La propuesta fue aprobada por el Senado, pero enfrenta un desafío considerable en la Cámara de Representantes.

## en09 · en→es-ES · friendly
**Source:** Can you grab the computer and drive me to the station?  
**Expect:** Spain: coge el ordenador, llévame en coche
- `hymt3-7b`: ¿Podéis coger el ordenador y llevarme a la estación?
- `hymt3-1.8b`: ¿Podés agarrar el computador y llevarme a la estación?
- `tgemma-4b`: ¿Podrías coger la computadora y llevarme a la estación?

## en10 · en→es-419 · friendly
**Source:** Can you grab the computer and drive me to the station?  
**Expect:** LatAm: agarra/toma la computadora, llévame (no 'coger')
- `hymt3-7b`: ¿Podrían agarrar la computadora y llevarme a la estación?
- `hymt3-1.8b`: ¿Podés tomar el computador y llevarme a la estación?
- `tgemma-4b`: ¿Podrías tomar el ordenador y llevarme a la estación?

## en11 · en→es-ES · friendly
**Source:** It's raining cats and dogs out there.  
**Expect:** llueve a cántaros/a mares
- `hymt3-7b`: Está lloviendo a cántaros ahí fuera, ¿eh?
- `hymt3-1.8b`: ¡Hacía un trueno!
- `tgemma-4b`: Está lloviendo a cántaros afuera.

## en12 · en→es-419 · business
**Source:** Let's touch base next week to iron out the details.  
**Expect:** hablemos/pongámonos en contacto la próxima semana para afinar/pulir los detalles
- `hymt3-7b`: Convenzámonos de coordinar la próxima semana para definir los detalles.
- `hymt3-1.8b`: Quedemos en contactarnos la próxima semana para ajustar los detalles.
- `tgemma-4b`: Hablemos la semana que viene para aclarar los detalles.

## en13 · en→es-ES · medical
**Source:** The patient presented with acute shortness of breath.  
**Expect:** El paciente presentó disnea aguda / dificultad respiratoria aguda
- `hymt3-7b`: El paciente presentó disnea aguda.
- `hymt3-1.8b`: El paciente presentó dificultad respiratoria aguda.
- `tgemma-4b`: El paciente presentaba dificultad para respirar repentina.

## en14 · en→es-ES · general · ctx: A waiter speaking to a customer in a restaurant.
**Source:** Your table is ready.  
**Expect:** Su mesa está lista
- `hymt3-7b`: Vuestro mesa está lista.
- `hymt3-1.8b`: ¡Tu mesa está lista!
- `tgemma-4b`: Su mesa está lista.

## en15 · en→es-ES · general · ctx: A data analyst talking to a manager about a quarterly report.
**Source:** Your table is ready.  
**Expect:** Su tabla está lista (tabla, not mesa)
- `hymt3-7b`: Tu tabla ya está lista.
- `hymt3-1.8b`: Ya tengo la tabla lista.
- `tgemma-4b`: Su tabla está lista.

## en16 · en→es-ES · formal
**Source:** Can you send me the file?  
**Expect:** ¿Podría enviarme el archivo? (usted, conditional)
- `hymt3-7b`: ¿Podríais enviarme el archivo, por favor?
- `hymt3-1.8b`: Por favor, envíeme el archivo.
- `tgemma-4b`: ¿Podría enviarme el archivo?

## en17 · en→es-ES · friendly
**Source:** Can you send me the file?  
**Expect:** ¿Me pasas/mandas el archivo? (tú)
- `hymt3-7b`: ¿Me mandáis el archivo?
- `hymt3-1.8b`: ¡Pues envíame el archivo!
- `tgemma-4b`: ¿Podrías enviarme el archivo?

## ar01 · ar→es-ES · political
**Source:** أعربت الحكومة عن قلقها البالغ إزاء تصاعد أعمال العنف في المنطقة.  
**Expect:** El Gobierno expresó su profunda preocupación por la escalada de violencia en la región
- `hymt3-7b`: El Gobierno ha expresado su profunda preocupación por el aumento de los actos de violencia en la región.
- `hymt3-1.8b`: La administración expresó su profunda preocupación por el aumento de actos violentos en la región.
- `tgemma-4b`: The government expressed its deep concern about the escalating violence in the region.

## ar02 · ar→es-419 · formal
**Source:** يسرّنا دعوتكم لحضور حفل الافتتاح يوم الخميس المقبل.  
**Expect:** Nos complace invitarle(s) a la ceremonia de inauguración el próximo jueves
- `hymt3-7b`: Nos complace invitarlos a asistir a la ceremonia de inauguración el próximo jueves.
- `hymt3-1.8b`: Le complace que hayan invitado a asistir al evento de inauguración el próximo jueves.
- `tgemma-4b`: We are pleased to invite you to attend the opening ceremony next Thursday.

## ar03 · ar→es-ES · general
**Source:** الاستعدادات تجري على قدم وساق لاستقبال الوفد.  
**Expect:** idiom → a toda marcha / a pleno ritmo — not 'pie y pierna'
- `hymt3-7b`: Se están haciendo los preparativos a toda máquina para recibir a la delegación.
- `hymt3-1.8b`: Se están haciendo preparativos a toda velocidad para recibir al grupo.
- `tgemma-4b`: Las preparaciones están en marcha para recibir a la delegación.

## ar04 · ar→es-419 · business
**Source:** بهذا القرار ضربت الشركة عصفورين بحجر واحد.  
**Expect:** mató dos pájaros de un tiro
- `hymt3-7b`: Con esta decisión, la empresa logró satisfacer dos objetivos de manera simultánea.
- `hymt3-1.8b`: Con esta decisión, la empresa logró dos objetivos con una sola acción.
- `tgemma-4b`: With this decision, the company achieved two goals simultaneously.

## ar05 · ar→es-ES · political
**Source:** وبعد نقاش طويل، رُفعت الجلسة إلى الأسبوع القادم.  
**Expect:** se levantó/aplazó la sesión hasta la próxima semana
- `hymt3-7b`: Tras un largo debate, la sesión se ha aplazado hasta la próxima semana.
- `hymt3-1.8b`: Tras una larga deliberación, la sesión se trasladó al próximo semana.
- `tgemma-4b`: After a lengthy discussion, the meeting was adjourned until next week.

## eg01 · ar-EG→es-419 · friendly
**Source:** إزيك يا صاحبي؟ عامل إيه؟ وحشتني والله.  
**Expect:** ¿Qué onda/Qué tal, amigo? ¿Cómo estás? Te extrañé un montón, en serio
- `hymt3-7b`: ¿Qué onda, compa? ¿Qué andas haciendo? Me extrañaste, la verdad.
- `hymt3-1.8b`: ¿Cómo estás, amigo? ¿Qué tal? Me molestaste, por Dios.
- `tgemma-4b`: Hey mate, how are you? What's up? I really miss you.

## eg02 · ar-EG→es-419 · friendly
**Source:** مش فاضي النهارده، خليها بكرة إن شاء الله.  
**Expect:** Hoy no puedo/no tengo tiempo, dejémoslo para mañana, si Dios quiere/ojalá
- `hymt3-7b`: Hoy no tengo tiempo libre, que sea mañana, si Dios quiere.
- `hymt3-1.8b`: Hoy no me apetece, mañana si Dios quiere.
- `tgemma-4b`: I don't have time today, let's do it tomorrow, if possible.

## eg03 · ar-EG→es-ES · friendly
**Source:** الواد ده دمه خفيف أوي.  
**Expect:** Este chaval es muy gracioso/salado — not 'sangre ligera'
- `hymt3-7b`: El tío este está muy alegre, la verdad.
- `hymt3-1.8b`: El chico tiene el pulso muy ligero.
- `tgemma-4b`: This guy is incredibly laid-back.

## eg04 · ar-EG→es-ES · friendly
**Source:** هو انت بتهزر؟ الكلام ده مينفعش خالص.  
**Expect:** ¿Estás de broma? Eso no puede ser / no vale para nada
- `hymt3-7b`: ¿En serio? ¡Eso no puede ser en absoluto!
- `hymt3-1.8b`: ¿Te estás burlando? Eso de verdad no se puede hacer.
- `tgemma-4b`: ¿Estás bromeando? Esto no es posible en absoluto.

## eg05 · ar-EG→es-419 · friendly
**Source:** الشغلانة دي مش جايبة همها.  
**Expect:** Este trabajo no vale la pena / no compensa
- `hymt3-7b`: Esta tarea no le quita el sueño.
- `hymt3-1.8b`: La tarea de esta mierda no va a llegar a nada.
- `tgemma-4b`: This situation is causing me a lot of stress.

## eg06 · ar-EG→es-ES · friendly
**Source:** اتفضل اقعد، البيت بيتك.  
**Expect:** Siéntate, estás en tu casa
- `hymt3-7b`: Ponete cómodo, este piso es vuestro.
- `hymt3-1.8b`: Tú vamos, siéntate, la casa es tuya.
- `tgemma-4b`: Please, have a seat. This is your home.

## es01 · es→en · friendly
**Source:** Me tomó el pelo con lo del examen.  
**Expect:** He was pulling my leg about the exam
- `hymt3-7b`: Heed screwed me over with the exam thing.
- `hymt3-1.8b`: I laughed at you about that exam.
- `tgemma-4b`: They really messed with me about the exam.

## es02 · es→en · political
**Source:** El Gobierno ha aprobado in extremis el decreto pese a la oposición de sus socios.  
**Expect:** at the last minute / at the eleventh hour; coalition partners
- `hymt3-7b`: The Government has last-minute approved the decree despite opposition from its coalition partners.
- `hymt3-1.8b`: The government narrowly approved the decree despite opposition from its partners.
- `tgemma-4b`: The government has approved the decree at the last minute, despite opposition from its partners.

## es03 · es→en · friendly
**Source:** ¡Qué guay! Nos vemos el finde.  
**Expect:** So cool! See you this weekend
- `hymt3-7b`: Awesome! See you this weekend.
- `hymt3-1.8b`: That's awesome! See you this weekend!
- `tgemma-4b`: That's great! See you this weekend.

## es04 · es→en · general
**Source:** No hay mal que por bien no venga.  
**Expect:** Every cloud has a silver lining
- `hymt3-7b`: Every cloud has a silver lining.
- `hymt3-1.8b`: Good things come to those who wait.
- `tgemma-4b`: Every cloud has a silver lining.

## es05 · es→ar · formal
**Source:** Estimado señor, le agradecería que me enviara la documentación a la mayor brevedad.  
**Expect:** MSA formal: السيد المحترم، أكون ممتنًا لو تفضلتم بإرسال الوثائق في أقرب وقت ممكن
- `hymt3-7b`: سيدي الكريم، أرجو من سيادتكم إرسال المستندات إليّ في أقرب وقت ممكن.
- `hymt3-1.8b`: أخي الكريم، أرجو أن ترسل لي المستندات في أسرع وقت ممكن.
- `tgemma-4b`: عزيزي السيد، سأكون ممتنًا لو أرسلت لي الوثائق في أقرب وقت ممكن.

## es06 · es→ar · political
**Source:** La oposición acusó al Ejecutivo de dar largas a la reforma.  
**Expect:** اتهمت المعارضة الحكومة بالمماطلة في الإصلاح
- `hymt3-7b`: اتهمت المعارضة السلطة التنفيذية بمماطلة إصلاح القانون.
- `hymt3-1.8b`: الأحزاب المعارضة اتهمت الحكومة بالإبطاء في إجراء الإصلاحات.
- `tgemma-4b`: The opposition accused the executive of delaying the reform.

## es07 · es→ar-EG · friendly
**Source:** Oye, ¿te apetece tomar algo después del curro?  
**Expect:** Egyptian: بقولك، تحب نشرب حاجة بعد الشغل؟
- `hymt3-7b`: يا عم، نفسك تشرب حاجة بعد الشغل؟
- `hymt3-1.8b`: يا عم، هتحب تشرب حاجة بعد الشغل؟
- `tgemma-4b`: يا صاحبي، إيه رأيك نطلب حاجة بعد الشغل؟

## es08 · es→ar-EG · friendly
**Source:** Estoy hecho polvo, me voy a la cama.  
**Expect:** Egyptian: أنا هلكان/مهدود خالص، هروح أنام
- `hymt3-7b`: أنا مهدود خالص، رايح أنام.
- `hymt3-1.8b`: أنا ضربت، هانامة
- `tgemma-4b`: أنا تعبت جداً، أنا رايح أنام.
