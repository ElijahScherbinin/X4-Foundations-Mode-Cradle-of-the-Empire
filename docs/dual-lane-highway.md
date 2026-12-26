# Инструкция: двухполосная зоновая магистраль (вперёд/назад)

Задача: соединить две зоны внутри сектора двунаправленной магистралью
(sechighway — между секторами, zonehighway — внутри сектора). Пара труб:
одна «вперёд», другая «назад».

ОТЛИЧИЕ ОТ ПРЕДЫДУЩЕЙ ВЕРСИИ (важно!):
Концы магистралей НЕ в координатах врат (зон), а РЯДОМ с ними —
на расстоянии ~10 км (10000 м). Сами зоны-врата остаются где стоят;
труба лишь визуально и физически начинается/заканчивается рядом с ними,
а не в их центре.

---

## Часть 0. АКСИОМЫ

**АКСИОМА 1 — Единицы.** Все координаты в метрах.

**АКСИОМА 2 — Правая дверь.** Для пилота, летящего по трубе, дверь ИЗ его
сектора (старт) — СПРАВА, дверь В сектор прибытия (финиш) — СЛЕВА.
Вектор вправо по курсу: `right = ( tz, −tx )`, где `t=(tx,0,tz)` — курс трубы.

**АКСИОМА 3 — Отступ от врат.** Концы сплайна смещаются от координат врат:
  - поперёк: `± right × 5000` (двухполосность: прямая труба правее, обратная
    левее; полосная ось отстоит от линии врат на 5000 м, трубы пары — на
    10000 м друг от друга);
  - вдоль: трубы начинаются/заканчиваются У ЗОН-ДВЕРЕЙ (привязка binding не
    меняется), но если нужно отодвинуть начало трубы от самих врат — позиции
    зон-дверей выбирают в 10 км от врат (это делается на этапе размещения
    зон, см. Часть 1).

**АКСИОМА 4 — Строение.** Макрос трубы (`standardsechighway` r=1000 для
межсекторных / `standardzonehighway` r=200 для внутрисекторных,
`ringlocalhighwayconfiguration`) + подключение (`ref="sechighways"` или
`ref="zonehighways"`) + привязка дверей к зонам:
`entrypoint → зона старта (exitpoint1)`, `exitpoint → зона финиша (entrypoint1)`.

**АКСИОМА 5 — Контроль.** `M + entrypoint = старт-точка`, `M + exitpoint =
финиш-точка`, где старт/финиш-точки — УЖЕ смещённые позиции (не координаты врат).

**АКСИОМА 6 — Файлы.** Новые префиксы макросов — через `index/macros.xml`.
Файлы `coe_*` — полные определения; файлы без префикса — diff (`add/remove/replace`).

**АКСИОМА 7 — Коннекты зон (только для zonehighway).** Каждая зона имеет 4 пары
шаблонных коннектов: Highway01..04Connection01/02_gate. Одна зона обслуживает
максимум 2 трубы (по одной паре коннектов на трубу). Перед использованием
проверяй, что коннект не занят другой трубой.

---

## Часть 1. Расчёт (для КАЖДОЙ трубы отдельно)

Входные данные:
- `G1` — позиция врат сектора-старта (кластерная или локальная, главное — одна
  система для всех точек);
- `G2` — позиция врат сектора-финиша;
- `lane` = +1 для прямой трубы (вперёд), −1 для обратной.

Порядок:

1.1. Старая ось: `v = G2 − G1`, `L = |v|`, `t0 = v / L`.

1.2. Правый вектор по курсу: `right = (t0z, −t0x)`.

1.3. Смещённые концы трубы (на полосе, рядом с вратами — АКСИОМЫ 2 и 3):
```
S = G1 + right × ( 5000 × lane )      — точка старта трубы
F = G2 + right × ( 5000 × lane )      — точка финиша трубы
```
(прямая труба уходит на полосу правее оси «врата–врата», обратная — левее;
между осями труб ровно 10000 м).

1.4. Новая геометрия:
```
M = (S + F) / 2
H = (F − S) / 2
L = |H|
t = H / L
Q = L / 4
```

1.5. yaw торцов: `yaw(entry) = atan2(tx, tz) × 180/π` (курс полёта),
`yaw(exit) = atan2(−tx, −tz) × 180/π`.

Рабочий пример (секторная труба, уже реализовано и работает — Хатиква II→III):
- врата/зоны: старт z022-сместим позже; базовые G1=(989595, −768497) (z010),
  G2=(80395208, 26955490) (z001), `t0=(0.9441101, 0.3296303)`,
  `right=(0.3296303, −0.9441101)`;
- прямая труба (lane=+1): `S = G1 + right×5000 = (991243.2, −773217.5)`,
  `F = G2 + right×5000 = (80396855.1, 26950790.7)`;
- `M=(40694049, 13088787)`, `H=(39692806, 13862004)`, `L=42047094`,
  `t=(0.9438377, 0.3297836)`, `Q=10511773`;
- `yaw(entry)=70.7669`, `yaw(exit)=−109.2331`.

---

## Часть 2. Файлы и правки

2.1. Макросы труб — в sechighways/zonehighways файл своего префикса
(например `coe_sechighways.xml` / `coe_zonehighways.xml`). Шаблон:
```xml
<macro name="coe_SH_<имя>_macro" class="highway">
  <component ref="standardsechighway" />
  <connections>
    <connection ref="entrypoint">
      <offset>
        <position x="EX" y="0" z="EZ" />
        <rotation yaw="YE" pitch="0" roll="0" />
      </offset>
    </connection>
    <connection ref="exitpoint">
      <offset>
        <position x="XX" y="0" z="XZ" />
        <rotation yaw="YX" pitch="0" roll="0" />
      </offset>
    </connection>
  </connections>
  <properties>
    <boundaries>
      <boundary class="splinetube">
        <!-- 5 точек: S, S+H/2, M, F−H/2, F; координаты АБСОЛЮТНЫЕ
             (вычисленные S и F из п. 1.3 минус M): sx=M.x−H.x ... -->
        <splineposition x="SX" y="0" z="SZ" tx="TX" ty="0" tz="TZ" weight="0" inlength="0" outlength="Q" />
        <splineposition x="S1X" y="0" z="S1Z" tx="TX" ty="0" tz="TZ" weight="1" inlength="Q" outlength="Q" />
        <splineposition x="MX" y="0" z="MZ" tx="TX" ty="0" tz="TZ" weight="1" inlength="Q" outlength="Q" />
        <splineposition x="F1X" y="0" z="F1Z" tx="TX" ty="0" tz="TZ" weight="1" inlength="Q" outlength="Q" />
        <splineposition x="FX" y="0" z="FZ" tx="TX" ty="0" tz="TZ" weight="0" inlength="Q" outlength="0" />
        <size r="1000" />
      </boundary>
    </boundaries>
    <controls>
      <linear><time /></linear>
      <angular><roll /></angular>
    </controls>
  </properties>
</macro>
```
Для zonehighway: `component ref="standardzonehighway"`, `size r="200"`,
добавить `<configuration ref="ringlocalhighwayconfiguration" ring="1" />`
в properties после controls. Координаты сплайна — ЛОКАЛЬНЫЕ относительно M
(пять точек: −H, −H/2, 0, +H/2, +H), а offset подключения в секторе/кластере = M.

2.2. Подключение (кластер для sechighway, сектор для zonehighway):
```xml
<connection name="coe_SH_<имя>_connection" ref="sechighways">
  <offset>
    <position x="MX" y="0" z="MZ" />
  </offset>
  <macro ref="coe_SH_<имя>_macro" connection="cluster">
    <connections>
      <connection ref="entrypoint">
        <macro path="../../<сектор-старт>_connection/<зона старта>_connection" connection="exitpoint1" />
      </connection>
      <connection ref="exitpoint">
        <macro path="../../<сектор-финиш>_connection/<зона финиша>_connection" connection="entrypoint1" />
      </connection>
    </connections>
  </macro>
</connection>
```
Для zonehighway: `ref="zonehighways"`, один `../` (уровень сектора),
`connection="HighwayNNConnection01_gate"` у зоны старта и
`HighwayNNConnection02_gate` у зоны финиша (NN свободен, см. АКСИОМУ 7).

---

## Часть 3. Чек-лист

3.1. Well-formed всех изменённых .xml.

3.2. Проверка АКСИОМЫ 5 для обеих труб пары.

3.3. Расстояние между осями труб пары = 10000 м; каждая ось отстоит от линии
врат на 5000 м; концы труб НЕ совпадают с координатами врат (отступ по полосе
виден на карте).

3.4. Для zonehighway: коннекты зон не пересекаются с другими трубами (АКСИОМА 7).

3.5. Сборка `scripts\build.ps1` → `build\global\*` → перезапуск. Тест: полёт в
обоих направлениях, влет в правую по курсу воронку.
