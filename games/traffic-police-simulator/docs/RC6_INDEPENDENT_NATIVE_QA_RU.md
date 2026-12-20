# RC6: независимая проверка игры

Godot 4.8.stable.official.6b1d9928d, headless. Проверена копия обычной точки входа res://main.tscn из версии 1.7.0-rc.6 (Android Test versionCode 76), а не отдельная сцена-демонстрация. Ввод движка: InputEventScreenTouch, InputEventMouseButton и InputEventKey. Только вымышленные одноразовые профили. Для детерминированности отдельные сценарии выбирают заранее заданные позиции, ранг или игровой бюджет. При тестировании автосохранения основная физика и таймеры игры работают; отдельное испытание действительно перезапускает процесс.

Подтверждённые изменения: после потери фокуса без отпускания ПКМ прицел отключается; после кратковременного отказа записи игровой остаток сам сохраняется; длинные русские подписи перезарядки и прицела не накладываются. Внешняя установка APK на устройство, отрисованные кадры, удобство удержания реальным пальцем, нагрев и Play не проверены этим прогоном. Это проверка игровой сцены, а не доказательство подписи, публикации, загрузки или запуска APK.

Манифест 294 входных файлов игры/сцен/тестов/настроек до добавления двух внешних аудиторских скриптов: afb83cb1957d4c41c8edc1033c2157d5dc6b844ff49e68ef01e699b86281f291.
PlayerLoadout.gd: 0de9afa80cd80fefddee2b2f23479c666b0381ce22c296762a7c6e7d81196581; patrol.gd: 6888369b0e0a42fc0a2cdf9dee66f5ed145c1327902c9012608a80633778892d.

26 успешных отдельных запусков (25 перечислены ниже, ещё один — расширенная раскладка). 146 функциональных утверждений в шести целевых прогонах: 89 обычный полный игровой путь, 6 новый OS-процесс, 30 публичные API, 6 перенос существующего сохранения RC4, 7 автоcохранение/пауза, 8 пустая улица. Отдельная геометрическая матрица проводит 2297 сравнений прямоугольников/ввода для шести иконок в восьми размерах экрана × два режима прицела; минимальный измеренный зазор 12 логических пикселей. Эти сравнения не являются 2297 разными функциями игры.

Регрессии: сценарии RC5 по ночным маршрутам с тремя начальными состояниями (по 7200 тиков), рация, отказ/таймаут передачи, новый вызов во время работы первого экипажа, отсутствие повторного подкрепления, медрезерв, смены трёх служб, 4 профиля специализации/старый профиль, старый жезл/радар и автомобильный рынок с реальным вождением и парковкой.

### Указатели завершившихся сценариев

- api: EQUIPMENT_PUBLIC_API_OK; код процесса 0; SHA256 журнала 760303088b8e74631ee38f033207cc1e376e2f0237aee36bf82da8346a14f174.
- autosave: EQUIPMENT_INTEGRATED_BLACKBOX_OK; код процесса 0; SHA256 журнала 5bc1d8f2d2bcf72a194ec7b26be7edda0eab9e3e97ee5a055276a1364da3fa0c.
- backup: SERVICE_BACKUP_RESUME_OK; код процесса 0; SHA256 журнала b5342ddb46b62ee7b9456081346b7c7e3b20c8a24fe815038c1c162220709c15.
- duty_fire: DUTY_FLOW_OK; код процесса 0; SHA256 журнала 089b241cd38a15e8209f75a9534fdd68fe0d1d157f24923039ff517dbd808639.
- duty_medical: DUTY_FLOW_OK; код процесса 0; SHA256 журнала cd724feb8aebf64fe9cb269a852af42bf7dcd405d8997131731e1479071b947b.
- duty_police: DUTY_FLOW_OK; код процесса 0; SHA256 журнала be30db3bf4b6778a201725791b40e588112842f5b88b739613a2275c3c122c38.
- empty_street: EQUIPMENT_INTEGRATED_BLACKBOX_OK; код процесса 0; SHA256 журнала 9ac67e3d7aff87de7451a10463a60c5607f3be6151cdc09100fbf9a260256067.
- handoff_timeout: SERVICE_HANDOFF_RECOVERY_OK; код процесса 0; SHA256 журнала f8fdce3f3443cf02c3e1e9c4d50fd6c612e27af0781bcb8bc4d4a46900a7c795.
- interactive: EQUIPMENT_INTEGRATED_BLACKBOX_OK; код процесса 0; SHA256 журнала ee7defe4abc0f2929bc4993d17b5e18147e7638befb97a48b9f8f56930967565.
- legacy: EQUIPMENT_INTEGRATED_BLACKBOX_OK; код процесса 0; SHA256 журнала 6124d6648d2828656f70eee656fe8666c58ce0fbbd259ddd93f7016e9d649e1c.
- medical: RESERVE_SCENE_OK; код процесса 0; SHA256 журнала 116ac163380660cd6d488b01f0a6ae84a2652ade3b6c96430cd9d1a6a2398d6e.
- next: NEXT_AFTER_HANDOFF_OK; код процесса 0; SHA256 журнала c6e3dd8536602f50533e3b3abdaa97c2ca0a0fabc5752dcd9de727e16ce79c5f.
- night_167031: NIGHT_ROUTES_OK seed=167031 verified_circuits=true; код процесса 0; SHA256 журнала d7ecc1fee7bcc275dbef94d4129622bb110aa3c2627daf8764473eee5f2b8753.
- night_728931: NIGHT_ROUTES_OK seed=728931 verified_circuits=true; код процесса 0; SHA256 журнала edbff60dfd84918f9f7d420d43a247fb3c02f1ab9e26824d3558bcb016c10cc3.
- night_813004: NIGHT_ROUTES_OK seed=813004 verified_circuits=true; код процесса 0; SHA256 журнала 3c3cd16dd021c5b6e168771299e84b1cdf25afc97b3fc95421f38e75f0a80c12.
- old_market: PRIVATE_CAR_MARKET_OK; код процесса 0; SHA256 журнала 7ae11adb318921cb2437cb7be1e3a35d4f4704fb9a5842f90e6fd84227f95666.
- old_radio: PLAYABILITY_AUDIT checks_failed=0; код процесса 0; SHA256 журнала f33a948f4871de603c9722ba7e7508affd4014577499662616387058752bd990.
- old_tray: FIELD_EQUIPMENT_TRAY_OK; код процесса 0; SHA256 журнала 078f35dab6eb54ca3ed3422f04f10f44c5e6c31dc8155b0a4635665cd5e8979a.
- rc5_radio: SINGLE_RADIO_OFFER checks_failed=0; код процесса 0; SHA256 журнала 2ee6ef921d0d83b87f151cffbe5a640ae654453d85981fc3b38a0fd6cd27e1a2.
- refused: SERVICE_HANDOFF_RECOVERY_OK mode=refused; код процесса 0; SHA256 журнала 08febbde494b74155646c25b6217c295a50ef181d3f7274a27cb63c393afdc18.
- reopen: EQUIPMENT_INTEGRATED_BLACKBOX_OK; код процесса 0; SHA256 журнала 99f11eaae5a4529a810d3e08d2fa76baca50d757cba77b7c6fd0a7a676347a0f.
- specialty_1: POLICE_SPECIALTY_OK; код процесса 0; SHA256 журнала 46d48d3cc0b36c6a79e473be36956a09a050aae89cc4cae4d8b853505e1cef7a.
- specialty_2: POLICE_SPECIALTY_OK; код процесса 0; SHA256 журнала 1f514a0832ec140a8826c08ba06348477e9b89835af1958718203302c45eb64a.
- specialty_3: POLICE_SPECIALTY_OK; код процесса 0; SHA256 журнала 4cb298dd0074e59241de606e7fd3b84d44756b7c874422d1764fe3e0bbeac3f9.
- specialty_4: POLICE_SPECIALTY_LEGACY_OK; код процесса 0; SHA256 журнала 00fa928ef434c7248d97b10e5b2c33332ed8fba5ab164419074f58ebd12604e4.
- active_layout: EQUIPMENT_ACTIVE_LAYOUT poses=16 all_icons=6 min_gap=12.0; SHA256 журнала 9cef93ba02ef3d858d3362fe603bb452d02ac2b0012171d644dcddc04df3f463.
