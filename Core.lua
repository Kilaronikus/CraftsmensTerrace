local addon = ...
local prefix, version = "CTerrace01", "0.9.5b"
local net={sent=0,received=0}
local frame = CreateFrame("Frame")
local peers, recent = {}, {}
local db, registered, token, started, panel, box
local sent, received, replies = 0, 0, 0
local echoes, failed, guild, generation = 0, false, nil, 0
local protocols={}
local wire = ":1:"..version
local last = "idle"
local registration, verification, storage, persistence
local prefixResults = Enum and Enum.RegisterAddonMessagePrefixResult
local sendResults = Enum and Enum.SendAddonMessageResult
local defaultPrefix = { Success = 0, DuplicatePrefix = 1, InvalidPrefix = 2, MaxPrefixes = 3 }
local L = { title = "Craftsmen's Terrace", copy = "Ctrl+C to copy  |  Esc to close",
  hint = "/cterrace ping   /cterrace users   /cterrace test   /cterrace sync" }
local loc={mode="enUS",names={},spells={},queue={},seen={},head=1,translations=0}
local function T(key)
    return loc.words and loc.words[key] or key
end
-- Build just the active UI dictionary. Identifiers in the journal and recipes
-- never pass through this table.
function loc.dictionary()
    if loc.mode=="enUS" then return end
    loc.words={}
    for line in ([=[
Open|Відкриті|Открытые
In Progress|У роботі|В работе
Ready|Готові|Готовые
+ New Order|+ Замовлення|+ Заказ
New Order|Нове замовлення|Новый заказ
Take Order|Взяти в роботу|Взять заказ
Mark as Ready|Готово|Готово
Confirm Receipt|Отримано|Получено
Confirm Enchant|Підтвердити чари|Подтвердить чары
Cancel Order|Скасувати|Отменить заказ
Release Order|Відмовитися|Отказаться
Back to Work|У роботу|В работу
No orders|Немає замовлень|Нет заказов
Guild|Гільдія|Гильдия
Hide Samples|Сховати зразки|Скрыть образцы
Show Samples|Зразки|Образцы
Diagnostics|Діагностика|Диагностика
Customer|Замовник|Заказчик
Crafter|Ремісник|Ремесленник
Completed in|Виконано за|Выполнено за
Time since posted|Від розміщення|С размещения
Part of order|Частина замовлення|Часть заказа
Orders|Замовлення|Заказы
Settings|Налаштування|Настройки
Catalog|Каталог|Каталог
Craftsmen|Ремісники|Ремесленники
Workshop|Майстерня|Мастерская
History|Історія|История
Basket|Кошик|Корзина
Search|Пошук|Поиск
Details|Подробиці|Подробности
My Orders|Мої замовлення|Мои заказы
Group by Item|За предметом|По предмету
Your order|Ваше замовлення|Ваш заказ
Pending|Очікування|Ожидание
Provisional|Попередньо|Предварительно
Witnessed|Засвідчено|Засвидетельствовано
Replicated|Є копія|Есть копия
Verified|Підтверджено|Подтверждено
Unverified|Без перевірки|Без проверки
Conflict|Конфлікт|Конфликт
Version mismatch|Різні версії|Разные версии
Ver. mismatch|Різні версії|Разные версии
Checking...|Перевірка…|Проверка…
B6 Compatible:|Сумісні B6:|Совместимы B6:
Replies:|Відповіді:|Ответы:
Incoming only|Лише вхідні|Только входящие
No replies|Без відповідей|Нет ответов
Idle|Без дій|Ожидание
Guild orders|Замовлення гільдії|Заказы гильдии
Local orders|Місцеві замовлення|Локальные заказы
Local|Локально|Локально
Shared with guild|Видно гільдії|Видно гильдии
Quantity|Кількість|Количество
Qty /|К-сть /|Кол-во /
Applications|Кількість чар|Число чар
Casts /|Чари /|Чары /
Comment|Коментар|Комментарий
Comments|Коментарі|Комментарии
No comment|Без коментаря|Без комментария
Total reward|Винагорода|Награда
Reward|Винагорода|Награда
Not specified|Не вказано|Не указано
Guild Order|Для гільдії|Для гильдии
Personal Order|Особисте|Личный заказ
Allow partial fulfillment|Дозволити виконання частинами|Разрешить по частям
Merge with existing order|Додати до наявного|Объединить с текущим
Item name or enchant • drag an item here|Назва предмета чи чар • перетягніть предмет сюди|Название предмета или чар • перетащите предмет сюда
Edit Order|Змінити замовлення|Изменить заказ
Create Order|Замовити|Заказать
Order too large. Shorten the comment or publish separately.|Завелике замовлення. Скоротіть коментар або опублікуйте окремо.|Заказ слишком большой. Сократите комментарий или опубликуйте отдельно.
Order rejected. Check the draft and journal.|Відмовлено. Перевірте чернетку та журнал.|Отказано. Проверьте черновик и журнал.
Published %d. Drafts left: %d. %s|Опубліковано %d. Залишилось %d. %s|Опубликовано %d. Осталось %d. %s
Duplicate|Копіювати|Копировать
Edit|Змінити|Изменить
Save|Зберегти|Сохранить
Close|Закрити|Закрыть
Confirm|Підтвердити|Подтвердить
Accept|Прийняти|Принять
Cancel|Назад|Назад
Available:|Доступно:|Доступно:
Remaining in|Залишок у|Остаток в
Max|Макс.|Макс.
Take Anyway|Все одно взяти|Всё равно взять
Order may be outdated|Можливо, замовлення застаріло|Заказ мог устареть
This order could already be filled or cancelled.|Замовлення вже могли виконати чи скасувати.|Заказ уже могли выполнить или отменить.
Check the remaining quantity before crafting.|Перед роботою перевірте залишок.|Перед работой проверьте остаток.
Order changed. Select the card again.|Замовлення змінилося. Відкрийте картку знову.|Заказ изменился. Откройте карточку снова.
Order changed or action not allowed.|Замовлення змінилося або дію заборонено.|Заказ изменился или действие запрещено.
Conflicting history. Check with the customer.|Історії різняться. Уточніть у замовника.|Истории различаются. Уточните у заказчика.
Claim pending. Wait for Provisional before marking Ready.|Зачекайте попереднього підтвердження.|Дождитесь предварительного подтверждения.
Enter a whole quantity from 1 to|Введіть ціле число від 1 до|Введите целое число от 1 до
Enter a whole quantity from 1 to 9999.|Введіть ціле число від 1 до 9999.|Введите целое число от 1 до 9999.
Enter up to 999999 gold and 0–99 silver or copper.|До 999999 золотих і 0–99 срібних чи мідних.|До 999999 золотых и 0–99 серебряных или медных.
Enter a name and use plain text only.|Введіть назву звичайним текстом.|Введите название обычным текстом.
Unknown name. Choose a suggestion or drag a bag item.|Оберіть зі списку або перетягніть предмет із сумки.|Выберите из списка или перетащите предмет из сумки.
Choose a matching suggestion.|Виберіть зі списку.|Выберите из списка.
Guild orders require officer access.|Потрібні права офіцера.|Нужны права офицера.
This order belongs to another guild.|Це замовлення іншої гільдії.|Это заказ другой гильдии.
Confirming receipt archives the selected quantity.|Підтверджена кількість потрапить до архіву.|Подтверждённое количество попадёт в архив.
Confirm only after the enchant is applied.|Підтвердіть після накладання чар.|Подтвердите после наложения чар.
Meet in person. Use the non-traded slot for the gear.|Зустріньтеся. Покладіть річ у слот без передачі.|Встретьтесь. Поместите вещь в ячейку без передачи.
Click again to cancel all|Натисніть знову, щоб скасувати|Нажмите снова, чтобы отменить
open units.|од. залишку.|ед. остатка.
Full order only|Лише повністю|Только целиком
Materials|Матеріали|Материалы
Materials:|Матеріали:|Материалы:
Negotiable|За згодою|По договору
Mixed|Спільно|Совместно
Incomplete recipe data|Неповний рецепт|Неполный рецепт
No recipe in guild catalog|Рецепта немає в каталозі|Рецепта нет в каталоге
Select an item|Оберіть предмет|Выберите предмет
Enter a valid quantity|Вкажіть кількість|Укажите количество
Unknown recipe yield|Невідомий вихід|Неизвестный выход
Need|Потрібно|Нужно
Bag|У сумці|В сумке
Short|Бракує|Не хватает
In bags|У сумках|В сумках
Incomplete data • estimates only|Неповні дані • приблизний розрахунок|Неполные данные • примерный расчёт
Bag check for the full batch|Перевірка сумок для всієї партії|Проверка сумок для всей партии
Per selected quantity|На вибрану кількість|На выбранное количество
Scroll for more|Гортайте далі|Листайте дальше
Anonymous crafter|Анонімний ремісник|Анонимный ремесленник
Guild recipes still count. Your name and skill are hidden in the directory.|Рецепти враховуються. Ім’я й рівень професії приховані в довіднику.|Рецепты учитываются. Имя и уровень профессии скрыты в справочнике.
Orders and network identifiers remain visible.|Замовлення та мережеві ідентифікатори залишаються видимими.|Заказы и сетевые идентификаторы остаются видимыми.
Public profiles|Відкриті профілі|Открытые профили
Known craftsmen only|Лише з виконавцями|Только с исполнителями
Clear|Очистити|Очистить
All craftsmen|Усі ремісники|Все ремесленники
All professions|Усі професії|Все профессии
Items|Предмети|Предметы
Reagents per cast|Реагенти на чари|Реагенты на чары
Reagents per craft|Реагенти на виріб|Реагенты на изделие
Bag / req.|Є / треба|Есть / надо
No recipe recorded|Рецепт невідомий|Рецепт неизвестен
Incomplete reagent data|Неповний список реагентів|Неполный список реагентов
Open a profession to scan recipes.|Відкрийте професію для сканування.|Откройте профессию для сканирования.
Clear filters to see more items.|Скиньте фільтри, щоб побачити більше.|Сбросьте фильтры, чтобы увидеть больше.
Alchemy|Алхімія|Алхимия
Blacksmithing|Ковальство|Кузнечное дело
Cooking|Кулінарія|Кулинария
Enchanting|Накладання чар|Наложение чар
Engineering|Інженерія|Инженерное дело
First Aid|Перша допомога|Первая помощь
Fishing|Риболовля|Рыбная ловля
Herbalism|Травництво|Травничество
Leatherworking|Чинбарство|Кожевничество
Mining|Гірництво|Горное дело
Skinning|Зняття шкур|Снятие шкур
Tailoring|Кравецтво|Портняжное дело
Smelting|Виплавка|Выплавка
No work taken|Немає завдань|Нет работы
No materials required|Матеріали не потрібні|Материалы не нужны
Include negotiable materials|Враховувати матеріали за згодою|Учитывать материалы по договору
Ordered includes your active personal requests.|Замовлено враховує ваші активні особисті замовлення.|Заказано учитывает ваши активные личные заказы.
Order Missing|Замовити нестачу|Заказать остаток
Missing|Бракує|Дефицит
Ordered|Замовлено|Заказано
Scan the missing recipes to calculate materials.|Відскануйте відсутні рецепти.|Просканируйте недостающие рецепты.
Confirm personal orders with partial fulfillment and no reward.|Підтвердьте особисті замовлення частинами без оплати.|Подтвердите личные заказы по частям без оплаты.
Templates|Шаблони|Шаблоны
Use Add Item or Add to Basket in New Order.|Додайте предмет тут або з нового замовлення.|Добавьте предмет здесь или из нового заказа.
No saved templates|Немає шаблонів|Нет шаблонов
Template name|Назва шаблону|Название шаблона
Add to Basket|До кошика|В корзину
Add Item|Додати|Добавить
+ Add Item|+ Додати|+ Добавить
Save Item|Зберегти|Сохранить
Basket Item|Позиція кошика|Позиция корзины
Remove|Прибрати|Убрать
Save Template|Зберегти шаблон|Сохранить шаблон
Load|Завантажити|Загрузить
Delete|Видалити|Удалить
Clear Basket|Очистити кошик|Очистить корзину
Publish All|Опублікувати все|Опубликовать всё
Publish first|Опублікувати перші|Опубликовать первые
Enter a plain template name.|Введіть назву шаблону.|Введите название шаблона.
Saved template:|Збережено шаблон:|Сохранён шаблон:
Drafts are private. Publish All shares these orders with your guild.|Чернетки приватні. Після публікації їх побачить гільдія.|Черновики личные. После публикации их увидит гильдия.
Local mode. Publish All creates local orders only.|Локальний режим. Замовлення побачите лише ви.|Локальный режим. Заказы увидите только вы.
Basket draft  •  Not published|Чернетка кошика|Черновик корзины
Personal|Особисте|Личный
All Orders|Усі замовлення|Все заказы
My Work|Моя робота|Моя работа
Guild Orders|Для гільдії|Для гильдии
All Statuses|Усі стани|Все статусы
Completed|Виконано|Выполнено
Canceled|Скасовано|Отменено
Cancelled|Скасовано|Отменено
Partial|Частково|Частично
Posted|Створено|Создано
Closed|Закрито|Закрыто
Duration|Тривалість|Длительность
Status|Стан|Статус
Order details|Деталі замовлення|Детали заказа
Reading history...|Читання історії…|Загрузка истории…
No matching orders|Нічого не знайдено|Ничего не найдено
No recorded crafter|Виконавця не вказано|Исполнитель не указан
Summary|Підсумок|Итог
30 days|30 днів|30 дней
days|днів|дней
All time|Увесь час|Всё время
Previous|Назад|Назад
Next|Далі|Далее
Reset Filters|Скинути фільтри|Сбросить фильтры
Repeat Order|Повторити|Повторить
Notifications|Сповіщення|Уведомления
New work|Нові замовлення|Новые заказы
Disabled|Вимкнено|Отключено
Matching Orders|Такі самі предмети в роботі|Такие же предметы в работе
My Professions|Мої професії|Мои профессии
Include additional quantities|Сповіщати про дозамовлення|Уведомлять о дополнительных заказах
Known recipes only|Лише відомі рецепти|Только известные рецепты
Scanned professions|Відскановані професії|Просканированные профессии
Open a profession to scan your recipes.|Відкрийте професію для сканування рецептів.|Откройте профессию для сканирования рецептов.
My orders|Мої замовлення|Мои заказы
A crafter takes my order|Ремісник бере замовлення|Ремесленник берёт заказ
A crafter releases my order|Ремісник відмовляється|Ремесленник отказывается
My order is ready|Моє замовлення готове|Мой заказ готов
Delivery|Канали сповіщень|Каналы уведомлений
Chat message|Повідомлення в чаті|Сообщение в чате
Sound effect|Звуковий сигнал|Звуковой сигнал
Highlight the minimap button|Підсвічувати кнопку мінімапи|Подсветить кнопку мини-карты
Open Orders to clear the highlight.|Відкрийте замовлення, щоб зняти підсвітку.|Откройте заказы, чтобы убрать подсветку.
Test Notification|Тест сповіщення|Тест уведомления
Items and enchants you have in progress.|Предмети й чари, які ви вже взяли в роботу.|Предметы и чары, которые у вас в работе.
Products of the professions selected below.|Вироби вибраних нижче професій.|Изделия выбранных ниже профессий.
Your own order updates are controlled separately.|Власні замовлення налаштовуються окремо.|Свои заказы настраиваются отдельно.
Changes are saved automatically for this character.|Налаштування персонажа збережено.|Настройки персонажа сохранены.
All delivery methods are disabled.|Усі сповіщення вимкнено.|Все уведомления отключены.
Guild priority not confirmed|Пріоритет гільдії не підтверджено|Приоритет гильдии не подтверждён
Direct enchant|Чари на предмет|Чары на предмет
Order history|Історія замовлення|История заказа
Seen directly this session. The balance may have changed.|Отримано напряму. Залишок міг змінитися.|Получено напрямую. Остаток мог измениться.
Pending: wait before crafting.|Зачекайте підтвердження перед роботою.|Дождитесь подтверждения перед работой.
Concurrent claims can change this quantity after sync.|Одночасні заявки можуть змінити кількість.|Одновременные заявки могут изменить количество.
Parts • oldest first|Частини • спочатку найстаріші|Части • сначала старые
Total requested|Замовлено|Заказано
Received|Отримано|Получено
parts|част.|част.
Collapse|Згорнути|Свернуть
Expand|Розгорнути|Развернуть
Total:|Разом:|Итого:
Left-click: Toggle order board|ЛКМ — дошка замовлень|ЛКМ — доска заказов
Right-click: Diagnostics|ПКМ — діагностика|ПКМ — диагностика
Drag to move around the minimap|Перетягніть уздовж мінімапи|Перетащите вдоль мини-карты
Language|Мова|Язык
Automatic|Автоматично|Автоматически
Click to collapse this group.|Натисніть, щоб згорнути групу.|Нажмите, чтобы свернуть группу.
Click to expand this group.|Натисніть, щоб розгорнути групу.|Нажмите, чтобы развернуть группу.
Sample • resets on reload|Приклад • скидається після /reload|Пример • сбрасывается после /reload
Split order: use Duplicate to change the item or guild flag.|Створіть копію, щоб змінити предмет або позначку гільдії.|Создайте копию, чтобы изменить предмет или отметку гильдии.
Your share only   •   Excluded: %d ready, %d pending, %d incomplete recipes|Лише ваша частка   •   Пропущено готових %d, в очікуванні %d, неповних рецептів %d|Только ваша доля   •   Пропущено готовых %d, в ожидании %d, неполных рецептов %d
Apply with /reload|Застосуйте через /reload|Примените через /reload
Test notification|Тестове сповіщення|Тестовое уведомление
Achievement-style banner|Банер у стилі досягнень|Баннер в стиле достижений
Alerts wait until combat ends.|Сповіщення зачекають до кінця бою.|Уведомления появятся после боя.
New orders from %s: %d|Нові замовлення від %s: %d|Новые заказы от %s: %d
New work available|Нове замовлення|Новый заказ
Your order was taken|Ваше замовлення взято в роботу|Ваш заказ взят в работу
Your order is ready|Ваше замовлення готове|Ваш заказ готов
requested|замовляє|заказывает
added|додає|добавляет
released|повертає|возвращает
took|бере в роботу|берёт в работу
marked ready:|позначає готовим:|отмечает готовым:
Open:|Залишок:|Остаток:
Prefix error|Помилка префікса|Ошибка префикса
No guild|Без гільдії|Без гильдии
Send failed|Помилка передачі|Ошибка отправки
No full recipe|Неповний рецепт|Неполный рецепт
Self|Власне|Своё
Bags|Сумки|Сумки
Bag check for the customer share|Частка замовника у сумках|Доля заказчика в сумках
Bag check for the crafter share|Частка ремісника у сумках|Доля мастера в сумках
Select missing materials. Compatible Open orders will merge.|Виберіть нестачу. Сумісні замовлення об’єднаються.|Выберите недостающее. Совместимые заказы объединятся.
Click Save Template again to replace the saved list.|Натисніть ще раз для заміни шаблону.|Нажмите ещё раз для замены шаблона.
Click Load again to replace the current basket.|Натисніть ще раз для заміни кошика.|Нажмите ещё раз для замены корзины.
Click Delete again to remove the selected template.|Натисніть ще раз для видалення шаблону.|Нажмите ещё раз для удаления шаблона.
Click Clear Basket again to remove all draft items.|Натисніть ще раз, щоб очистити кошик.|Нажмите ещё раз, чтобы очистить корзину.
Sync busy or guild changed. Try again shortly.|Синхронізація зайнята або гільдія змінилась. Спробуйте ще.|Синхронизация занята или гильдия сменилась. Повторите позже.
Use Duplicate to change agreed materials or item.|Скопіюйте замовлення для зміни матеріалів або предмета.|Скопируйте заказ для изменения материалов или предмета.
Recipe too large. Choose Negotiable.|Завеликий рецепт. Виберіть «За згодою».|Рецепт слишком большой. Выберите «По договору».
Demo recipes cannot be added to the basket.|Зразки не можна додати до кошика.|Образцы нельзя добавить в корзину.
Use New Order to try a demo enchant.|Створіть замовлення для пробних чар.|Создайте заказ для пробных чар.
Turn off My Orders to see sample cards.|Вимкніть «Мої замовлення», щоб побачити зразки.|Отключите «Мои заказы», чтобы увидеть образцы.
Added to basket:|Додано в кошик:|Добавлено в корзину:
Waiting for item data. Try again shortly.|Очікуємо дані предмета. Повторіть пізніше.|Ждём данные предмета. Повторите позже.
This item cannot be supplied to another player.|Предмет не можна передати іншому гравцю.|Предмет нельзя передать другому игроку.
Total|Разом|Всего
qty|од.|шт.
orders|зам.|зак.
customer|замовник|заказчик
customers|замовників|заказчиков
Note|Коментар|Заметка
more|ще|ещё
Added|Додано|Добавлено
Published|Опубліковано|Опубликовано
Block|Блок|Блок
Remaining drafts:|Залишилось чернеток:|Осталось черновиков:
Last change:|Зміна:|Обновлено:
ago|тому|назад
Unknown|Невідомо|Неизвестно
]=]):gmatch("[^\r\n]+") do
        local key,uk,ru=line:match("^([^|]+)|([^|]+)|([^|]+)$")
        loc.words[key]=loc.mode=="ukUA" and uk or ru
    end
end
local function say(s) print("|cffedbc66CT|r " .. s) end
local emblem="Interface\\Icons\\Trade_BlackSmithing"
local function describe(ok, value, codes)
    if not ok then return "API error" end
    if type(value) == "number" and codes then
        for name, code in pairs(codes) do
            if code == value then return value.." ("..name..")" end
        end
    end
    return tostring(value).." ("..type(value)..")"
end
local function registerPrefix()
    local chat = C_ChatInfo or {}
    local codes = prefixResults or defaultPrefix
    registered, registration, verification = false, "missing", "missing"
    if type(chat.RegisterAddonMessagePrefix) == "function" then
        local ok, r = pcall(chat.RegisterAddonMessagePrefix, prefix)
        registration = describe(ok, r, codes)
        registered = ok and (r == true or (type(r) == "number" and
            (r == codes.Success or r == codes.DuplicatePrefix)))
    end
    if type(chat.IsAddonMessagePrefixRegistered) == "function" then
        local ok, active = pcall(chat.IsAddonMessagePrefixRegistered, prefix)
        verification = describe(ok, active)
        if ok and type(active) == "boolean" then registered = active end
    end
    if registered then frame:RegisterEvent("CHAT_MSG_ADDON") end
end
local function send(msg)
    if not registered or not IsInGuild() then last = "Unavailable: check guild and prefix" return false end
    if type(C_ChatInfo.SendAddonMessage) ~= "function" then last = "SendAddonMessage missing" return false end
    sent = sent + 1
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, msg, "GUILD")
    last = "Send result = "..describe(ok, result, sendResults)
    return ok and (result == true or result == (sendResults and sendResults.Success or 0))
end
local function incoming(list)
    local count,t = 0,GetTime()
    for name,entry in pairs(recent) do
        if t-entry.time>=60 then recent[name]=nil
        elseif entry.version and not peers[name] then
            count=count+1
            if list then say(name.."  v"..entry.version.." (incoming request)") end
        end
    end
    return count
end
local function networkStatus()
    if not registered then return T("Prefix error"),"DND" end
    if not IsInGuild() then return T("No guild") end
    if failed then return T("Send failed"),"DND" end
    if token then return T("Checking..."),"Away" end
    if net.data and replies>0 then
        local compatible=0
        for sender in pairs(peers) do if protocols[sender]=="6" then compatible=compatible+1 end end
        return T("B6 Compatible:").." "..compatible.."/"..replies,compatible>0 and "Online" or "Away"
    end
    if replies>0 then return T("Replies:").." "..replies,"Away" end
    if incoming()>0 then return T("Incoming only"),"Away" end
    return started and T("No replies") or T("Idle")
end
local function officerAccess()
    if not IsInGuild() then return false,"No guild" end
    local api=C_GuildInfo or {}
    local leader=api.IsGuildLeader or IsGuildLeader
    if leader then
        local ok,result=pcall(leader)
        if ok and result then return true,"Guild leader" end
    end
    local check=api.IsGuildOfficer or IsGuildOfficer
    if not check then return false,"Officer API unavailable" end
    local ok,result=pcall(check)
    if not ok or type(result)~="boolean" then return false,"Officer status unknown" end
    return result,result and "Officer" or "Member"
end
local catalog,scanStatus
local function countKeys(t)
    local n=0
    for _ in pairs(t or {}) do n=n+1 end
    return n
end
local function catalogReport()
    local guid=UnitGUID and UnitGUID("player")
    local available=0
    for _,entry in pairs(catalog) do
        if entry.orderable or entry.spellID then available=available+1 end
    end
    return "Catalog = "..available.."   Learned = "..countKeys(db.learnedRecipes[guid])..
        "   Scan = "..(scanStatus or "idle")
end
local function report(check,counts)
    local v,b,d,i = GetBuildInfo()
    local _,role=officerAccess()
    local rows = {L.title.." "..version, v.." / "..b.." / "..d.." / TOC "..i,
        "Locale = "..GetLocale().."   Guild = "..tostring(IsInGuild()),
        "Prefix registered = "..tostring(registered).."   Prefix = "..prefix,
        "RegisterAddonMessagePrefix = "..registration.."   Enum = "..type(prefixResults),
        "IsAddonMessagePrefixRegistered = "..verification,
        "SendAddonMessage = "..type(C_ChatInfo and C_ChatInfo.SendAddonMessage),
        "C_TradeSkillUI = "..type(C_TradeSkillUI).."   C_GuildInfo = "..type(C_GuildInfo),
        "Send attempts = "..sent.."   Received = "..received.."   Peers = "..replies,
        "Guild probe = "..networkStatus().."   Self echoes = "..echoes.."   Protocol = 1",
        "Guild orders = "..role,
        "Board = "..(net.data and "Guild" or "Local").."   Sent = "..net.sent.."   Applied = "..net.received,
        "B6 = "..(net.data and ("Guild key "..net.tag.."   Conflicts = "..net.conflicts) or net.reason or "Waiting for login"),
        net.stats and net.stats() or "Journal unavailable",
        (counts or "Catalog details: /cterrace catalog").."   Scan = "..(scanStatus or "idle"),
        "SavedVariables = "..storage.."   Loads = "..db.loads,
        "Local test = "..tostring(db.test or "none").."   Persistence = "..persistence, last}
    if check then rows[#rows+1]=check end
    db.report = table.concat(rows,"\n")
    return db.report
end
local function show()
    if not panel then
        panel = CreateFrame("Frame",nil,UIParent)
        panel:SetSize(700,516)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:EnableMouse(true)
        local bg = panel:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(.04,.05,.08,.98)
        local function label(y,s)
            local f = panel:CreateFontString(nil,"OVERLAY","GameFontNormal")
            f:SetPoint("TOP",0,y)
            f:SetText(s)
        end
        label(-16,L.copy)
        label(-486,L.hint)
        local close = CreateFrame("Button",nil,panel,"UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        close:SetScript("OnClick",function() panel:Hide() end)
        box = CreateFrame("EditBox",nil,panel)
        box:SetMultiLine(true)
        box:SetFontObject(GameFontHighlightSmall)
        box:SetSize(656,428)
        box:SetPoint("TOPLEFT",22,-44)
        box:SetAutoFocus(false)
        box:SetScript("OnEscapePressed",function() panel:Hide() end)
    end
    panel:Show()
    local function display(check,counts)
        box:SetText(report(check,counts))
        box:SetFocus()
        box:HighlightText()
    end
    panel:SetScript("OnUpdate",nil)
    if not net.data then display() return end
    local scan=net.inspect()
    local function advance()
        local ok,result,counts=pcall(scan)
        if not ok or result then
            panel:SetScript("OnUpdate",nil)
            display(ok and result or "Integrity = INCOMPLETE (unreadable data)",counts)
            return true
        end
    end
    if not advance() then
        display("Integrity = checking...")
        panel:SetScript("OnUpdate",advance)
        panel:SetScript("OnHide",function() panel:SetScript("OnUpdate",nil) end)
    end
end
local function resetNetwork()
    generation = generation+1
    if net.clearStats then net.clearStats() end
    net.sent,net.received=0,0
    sent,received,replies,echoes,last = 0,0,0,0,"idle"
    peers,recent,started,token,failed = {},{},nil,nil,false
end
local function probe(mode,quiet)
    if not registered or not IsInGuild() then
        if not quiet then say(networkStatus()) end
        return
    end
    if started and GetTime()-started < 10 then
        if not quiet then say("Wait 10 seconds between probes.") end
        return
    end
    generation = generation+1
    local round = generation
    peers, replies, started = {}, 0, GetTime()
    token = mode..math.random(100000,999999)
    failed = not send("Q"..token..wire)
    if not failed then
        if not quiet then say("Checking guild peers for 10 seconds...") end
        C_Timer.After(10,function()
            if generation ~= round then return end
            token = nil
            if not quiet then say("Other clients responding: "..replies) end
        end)
    else
        token = nil
        if not quiet then say(last) end
    end
end
local function guildChanged()
    local current = IsInGuild() and (GetGuildInfo and GetGuildInfo("player") or true) or false
    if current == guild then return end
    if guild == true and current then guild=current return end
    guild = current
    resetNetwork()
    local round = generation
    if guild and registered then
        C_Timer.After(4,function()
            if round == generation then probe("P",true) end
        end)
    end
end
local function isSelf(sender,kind,id)
    local player = UnitName and UnitName("player")
    if not player then return kind=="Q" and id==token end
    if sender==player then return true end
    local name,suffix = sender:match("^([^%s%-]+)[%s%-]+(.+)$")
    if name~=player then return false end
    -- Forever may append a space-separated suffix unlike the local realm.
    if kind=="Q" and id==token then return true end
    local realm = (GetNormalizedRealmName and GetNormalizedRealmName()) or
        (GetRealmName and GetRealmName())
    return not realm or suffix:gsub("%s",""):lower()==realm:gsub("%s",""):lower()
end
local function onMessage(msg,sender)
    if type(msg)~="string" or #msg>32 or type(sender)~="string" or sender=="" or not IsInGuild() then return end
    local kind,id,suffix = msg:match("^([QR])([PS]%d%d%d%d%d%d)(.*)$")
    if not kind then return end
    local boardProtocol=suffix:match(":(%d+)$")
    if kind=="R" and boardProtocol then suffix=suffix:gsub(":%d+$","") end
    local remote = suffix:match("^:1:(%d+%.%d+%.%d+%a?)$")
    if not remote and (suffix~="" or kind~="Q") then return end
    if isSelf(sender,kind,id) then
        echoes=echoes+1
        return
    end
    local t = GetTime()
    if kind=="Q" then
        if recent[sender] and t-recent[sender].time<10 then return end
        recent[sender]={time=t,version=remote}
        send("R"..id..(remote and (wire..":6") or ""))
    elseif id==token and t-started<10 and not peers[sender] then
        protocols[sender]=boardProtocol
        if net.discovery then net.discovery(sender,boardProtocol,remote) end
        peers[sender], replies = remote, replies+1
    else return end
    received=received+1
end
-- The preview stays in the existing TOC entry so a running client can /reload.
local board,minimapButton
local B = {
    columns = {"Open", "In Progress", "Ready"},
    preview = "Local orders  |  Guild: ",
    hint = "Click a card for details and actions.",
    new = "+ New Order",
    actions = {"Take Order","Mark as Ready","Confirm Receipt"},
    secondary = {"Cancel Order","Release Order","Back to Work"},
    empty = "No orders", guild = "Guild", hide = "Hide Samples", display = "Show Samples",
    debug = "Diagnostics", customer = "Customer", crafter = "Crafter",
    duration = "Completed in", elapsed = "Time since posted", part = "Part of order",
}
local function now()
    return GetServerTime and GetServerTime() or time()
end
local function duration(seconds)
    seconds = math.max(0, math.floor(seconds))
    local days = math.floor(seconds / 86400)
    return (days > 0 and days.."d " or "") ..
        string.format("%02d:%02d:%02d", math.floor(seconds/3600)%24, math.floor(seconds/60)%60, seconds%60)
end

-- Classic examples live outside SavedVariables and the guild directory.
B.enchants={
    {spellID=20034,title="Enchant Weapon - Crusader",materials={[14344]=4,[12811]=2}},
    {spellID=13898,title="Enchant Weapon - Fiery Weapon",materials={[11177]=4,[7078]=1}},
    {spellID=13890,title="Enchant Boots - Minor Speed",materials={[11177]=1,[7909]=1,[11174]=1}},
}
B.demoMats={[14344]="Large Brilliant Shard",[12811]="Righteous Orb",[11177]="Small Radiant Shard",
    [7078]="Essence of Fire",[7909]="Aquamarine",[11174]="Lesser Nether Essence"}
-- The sample board is rebuilt on reload. Never insert its rows into localBoards.
local function samples(epoch)
    local rows = {}
    local function add(stage,id,item,icon,qty,customer,age,crafter,finished,guild)
        local span=finished or age
        local posted=epoch-age
        rows[#rows+1] = {stage=stage, id=id, root=id:match("^%d+"), item=item, sample=true,
            accepted=stage>=2 and posted+math.floor(span/3) or nil,
            ready=stage>=3 and posted+math.floor(2*span/3) or nil,
            icon="Interface\\Icons\\"..icon, qty=qty, customer=customer, crafter=crafter,
            posted=epoch-age, finished=finished and epoch-age+finished, guild=guild}
    end
    add(1,"0127","Iron Bar","INV_Ingot_Iron",500,"Arthur",5055,nil,nil,true)
    add(1,"0128","Healing Potion","INV_Potion_51",30,"Arthur",900)
    add(1,"0129","Silk Cloth","INV_Fabric_Silk_01",120,"Uther",650)
    add(1,"0130","Linen Bag","INV_Misc_Bag_01",4,"Jaina",505)
    add(1,"0131","Mana Potion","INV_Potion_72",40,"Thrall",310)
    add(1,"0132","Healing Potion","INV_Potion_51",20,"Uther",176)
    add(1,"0133","Copper Bar","INV_Ingot_02",100,"Jaina",42)
    add(1,"0134","Heavy Leather","INV_Misc_LeatherScrap_07",60,"Arthur",26)
    add(2,"0127-1","Iron Bar","INV_Ingot_Iron",300,"Arthur",5055,"Thrall",nil,true)
    add(2,"0124","Greater Healing Potion","INV_Potion_52",50,"Uther",91234,"Jaina")
    add(2,"0126","Linen Bag","INV_Misc_Bag_01",6,"Thrall",7212,"Arthur")
    add(3,"0127-2","Iron Bar","INV_Ingot_Iron",200,"Arthur",5055,"Jaina",nil,true)
    add(3,"0125","Mana Potion","INV_Potion_72",10,"Jaina",8432,"Uther")
    for stage,e in ipairs(B.enchants) do
        add(stage,"014"..stage,e.title,"Trade_Engraving",stage==1 and 2 or 1,
            "Jaina",120*stage,stage>1 and "Uther" or nil)
        rows[#rows].spellID=e.spellID
    end
    return rows
end

local function fill(parent,r,g,b,a,inset,layer)
    local t = parent:CreateTexture(nil,layer or "BACKGROUND")
    inset = inset or 0
    t:SetPoint("TOPLEFT",inset,-inset)
    t:SetPoint("BOTTOMRIGHT",-inset,inset)
    t:SetColorTexture(r,g,b,a)
    return t
end
local function parchment(parent,inset,alpha)
    local paper=parent:CreateTexture(nil,"BORDER")
    paper:SetDrawLayer("BORDER",1)
    paper:SetPoint("TOPLEFT",inset,-inset)
    paper:SetPoint("BOTTOMRIGHT",-inset,inset)
    paper:SetTexture("Interface\\QuestFrame\\QuestBG")
    -- QuestBG fades into transparent padding below the torn paper edge.
    paper:SetTexCoord(.04,.56,.04,.60)
    paper:SetVertexColor(.86,.72,.53,alpha)
end
local function textAt(parent,font,x,y,width,align)
    local label = parent:CreateFontString(nil,"OVERLAY",font)
    label:SetPoint("TOPLEFT",x,-y)
    label:SetWidth(width)
    label:SetJustifyH(align or "LEFT")
    label:SetWordWrap(false)
    return label
end
local function button(parent,x,y,width,caption,click)
    local btn = CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    btn:SetPoint("TOPLEFT",x,-y)
    btn:SetSize(width,24)
    btn:SetText(caption)
    btn:SetScript("OnClick",click)
    return btn
end
local function strip(parent,x,y,width,height,r,g,b,layer)
    local t = parent:CreateTexture(nil,layer or "BORDER")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetSize(width,height)
    t:SetColorTexture(r,g,b,1)
    return t
end
local function inventorySlot(parent,x,y,size)
    local icon = parent:CreateTexture(nil,"ARTWORK")
    -- Keep item art above opaque merchant panels even when WoW batches textures.
    icon:SetDrawLayer("ARTWORK",1)
    icon:SetPoint("TOPLEFT",x,-y)
    icon:SetSize(size,size)
    icon:SetTexCoord(.06,.94,.06,.94)
    local rim = parent:CreateTexture(nil,"OVERLAY")
    rim:SetPoint("CENTER",icon,"CENTER")
    rim:SetSize(size*1.64,size*1.64)
    rim:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    return icon
end
local function spellInfo(key)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok,s=pcall(C_Spell.GetSpellInfo,key)
        if ok and s and s.name then return s.name,s.iconID,s.spellID end
    end
    if GetSpellInfo then
        local ok,name,_,icon,_,_,_,id=pcall(GetSpellInfo,key)
        if ok then return name,icon,id end
    end
end
function B.action(o)
    if o.spellID and o.stage==3 then return T("Confirm Enchant") end
    return B.actions[o.stage]
end
local function orderIcon(o)
    if o.spellID then
        local _,icon=spellInfo(o.spellID)
        if icon and icon~=0 then return icon end
    end
    local icon=o.icon
    if icon and icon~=0 and icon~="" then return icon end
    local lookup=(C_Item and C_Item.GetItemIconByID) or GetItemIcon
    if o.itemID and lookup then
        local texture=lookup(o.itemID)
        if texture and texture~=0 and texture~="" then return texture end
    end
    return "Interface\\Icons\\INV_Misc_Note_01"
end
function B.demoEntry(e)
    return {title=e.title.." [Demo]",spellID=e.spellID,sample=true,
        icon=orderIcon({spellID=e.spellID,icon="Interface\\Icons\\Trade_Engraving"})}
end
-- Local sandbox: the same character can play both roles until guild sync arrives.
local function localOrders()
    local key = UnitGUID("player")
    if not key then return end
    db.localBoards = db.localBoards or {}
    db.localBoards[key] = db.localBoards[key] or {serial=0,orders={},comments={}}
    return db.localBoards[key]
end
local function plainComment(s)
    return not s:gsub("\n",""):find("[|%c]")
end
-- One history per order. Parts never copy or consume comment quantities.
local function addComment(data,root,text,qty,at)
    text=(text or ""):match("^%s*(.-)%s*$")
    if text=="" then return end
    local list=data.comments[root] or {}
    data.comments[root]=list
    for _,entry in ipairs(list) do
        if entry.text==text then
            entry.qty=entry.qty+qty
            entry.at=math.min(entry.at,at)
            return
        end
    end
    list[#list+1]={text=text,qty=qty,at=at}
end
local function commentsFor(data,o)
    if o and o.sample and o.note and o.note~="" then
        return {{text=o.note,at=o.posted,qty=o.qty}}
    end
    if o and not o.sample then return data.comments[o.root] end
end
-- Keep stage 5 for compatibility with previously archived records.
-- Preserve unexpected SavedVariables instead of silently replacing them.
function net.quarantine(path,value)
    if type(db.recovery)~="table" then
        db.recovery=db.recovery~=nil and {{path="recovery",value=db.recovery}} or {}
    end
    db.recovery[#db.recovery+1]={path=path,value=value}
end
function net.ensure(parent,key,path)
    local value=parent[key]
    if type(value)~="table" then
        if value~=nil then net.quarantine(path or key,value) end
        parent[key]={}
    end
    return parent[key]
end
function net.normalizeBoard(data,key)
    for _,k in ipairs({"orders","comments","versions","verified"}) do net.ensure(data,k,key.."/"..k) end
    if data.journal~=nil and type(data.journal)~="table" and next(data.orders) then
        net.quarantine(key.."/unverified cache",{orders=data.orders,comments=data.comments,versions=data.versions})
    end
    for _,k in ipairs({"invalid","held","journal"}) do
        if data[k]~=nil then net.ensure(data,k,key.."/"..k) end
    end
    local n=data.serial
    if type(n)~="number" or n<0 or n%1~=0 or n>999999999 then
        if n~=nil then net.quarantine(key.."/serial",n) end
        data.serial=0
        for _,row in pairs(data.orders) do
            if type(row)=="table" then
                data.serial=math.max(data.serial,tonumber(tostring(row.id):match("^L(%d+)$")) or 0)
            end
        end
    end
end
local function migrateBoards(boards)
    for _,data in pairs(boards or {}) do
        data.comments=data.comments or {}
        for _,o in ipairs(data.orders or {}) do
            if o.note then
                addComment(data,o.root,o.note,o.qty,o.posted)
                o.note=nil
            end
            if o.stage==4 then
                o.stage=5
                o.archived=o.archived or o.finished or now()
            elseif o.stage<=3 and o.since then
                if o.stage==1 then o.opened=o.since end
                o.since,o.spent=nil,nil
            end
        end
    end
end
local function phaseTime(o,i,stamp)
    local first,last
    if i==1 then
        first,last=o.opened or o.posted,o.accepted
    elseif i==2 then
        first,last=o.accepted,o.ready
    else
        first,last=o.ready,o.finished
    end
    return first and math.max(0,(last or stamp)-first) or 0
end
local function transition(o,primary,stamp,actor)
    local stage = o.stage
    if primary then
        if stage==1 then o.crafter,o.accepted = actor or UnitName("player"),stamp
        elseif stage==2 then o.ready = stamp
        elseif stage==3 then
            o.stage,o.finished,o.archived=5,stamp,stamp
            return
        else return end
        o.stage = stage+1
    elseif stage==1 then
        o.stage,o.cancelled = 6,stamp
    elseif stage==2 then
        o.stage,o.crafter,o.accepted = 1,nil,nil
        o.opened,o.ready=stamp,nil
    elseif stage==3 then
        -- Keep the acceptance time: waiting in Ready counts when work resumes.
        o.stage,o.ready = 2,nil
    end
end

-- Check the item template, not whether one particular copy has been equipped.
local blockedItem="This item cannot be supplied to another player."
local function itemDetails(value)
    local info=(C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not info then return end
    local ok,title,link,_,_,_,_,_,_,_,icon,_,classID,_,bind=pcall(info,value)
    if not ok or not title or not classID or not bind then return end
    local types=Enum and Enum.ItemBind or {}
    local classes=Enum and Enum.ItemClass or {}
    local allowed=classID~=(classes.Questitem or 12) and
        (bind==(types.None or 0) or bind==(types.OnEquip or 2) or bind==(types.OnUse or 3))
    return title,link,icon,allowed
end

-- A free-text order from an earlier version is not evidence of an item.
local function clientEntry(text)
    local title,link,icon,allowed=itemDetails(text)
    local id=type(link)=="string" and tonumber(link:match("item:(%d+)"))
    if id and id>0 and title:lower()==text:lower() then
        if not allowed then return nil,blockedItem end
        return {title=title,id=id,icon=icon}
    end
    if text:lower():match("^enchant .+ %- .+") then
        local name,texture,id=spellInfo(text)
        if name and name:lower()==text:lower() and type(id)=="number" and id>0 then
            return {title=name,spellID=id,icon=texture}
        end
    end
end

-- Catalog names are shared across characters of the same locale. Recipe
-- knowledge belongs to the character that opened the profession.
local pending,revision={},0
local function query(fn,...)
    if not fn then return end
    local ok,value=pcall(fn,...)
    if ok then return value end
end
local function addProfession(e,role,profession)
    if not e or not role or type(profession)~="string" or profession=="" then return end
    e[role]=e[role] or {}
    if not e[role][profession] then
        e[role][profession]=true
        revision=revision+1
    end
end
local gatheredBy={}
local madeBy={[929]="Alchemy",[3827]="Alchemy",[118]="Alchemy",[858]="Alchemy",[1710]="Alchemy",[3928]="Alchemy",[13446]="Alchemy",[2455]="Alchemy",[3385]="Alchemy",[6149]="Alchemy",[13443]="Alchemy",[13444]="Alchemy"}
for _,id in ipairs({2840,2841,2842,3575,3576,3577,3859,3860,6037,11371,12359}) do madeBy[id]="Mining" end
local function professionLabel(e)
    local source=gatheredBy[e.id]
    if not e.createdBy and not e.usedBy then return T(source or madeBy[e.id]) end
    local names,seen={},{}
    if source then names[1],seen[source]=source,true end
    local function append(roles)
        if not roles then return end
        local sorted={}
        for name in pairs(roles) do
            if not seen[name] then sorted[#sorted+1]=name end
        end
        table.sort(sorted)
        for _,name in ipairs(sorted) do
            names[#names+1],seen[name]=name,true
        end
    end
    if not e.createdBy and madeBy[e.id] then append({[madeBy[e.id]]=true}) end
    append(e.createdBy)
    append(e.usedBy)
    for i,n in ipairs(names) do names[i]=T(n) end
    if #names<2 then return names[1] end
    return names[1].."/"..names[2]..(#names>2 and (" +"..(#names-2)) or "")
end
local function remember(id,title,icon,spell)
    if type(id)~="number" or id<=0 or type(title)~="string" or title=="" or title:find("[|%c]") then return end
    local key=(spell and "s" or "i")..id
    local e=catalog[key] or (not spell and pending[id]) or {}
    if e.title~=title or (icon and icon~=e.icon) then
        revision=revision+1
    end
    e.title,e.icon=title,icon or e.icon
    if spell then e.spellID=id else e.id=id e.orderable=true pending[id]=nil end
    if loc.enqueue then loc.enqueue(e) end
    catalog[key]=e
    return e
end
local function readItem(id,role,profession,link)
    if type(id)~="number" or id<=0 then return end
    local cached=catalog["i"..id]
    if cached and cached.orderable then
        addProfession(cached,role,profession)
        return cached
    end
    local title,_,icon,allowed=itemDetails(link or id)
    if allowed==nil then
        -- Several recipes can reference the same item before its data arrives.
        pending[id]=pending[id] or cached or {}
        addProfession(pending[id],role,profession)
        return nil,"Waiting for item data. Try again shortly."
    end
    if not allowed then
        pending[id]=nil
        if cached then catalog["i"..id]=nil revision=revision+1 end
        return nil,blockedItem
    end
    local e=remember(id,title,icon)
    addProfession(e,role,profession)
    return e
end
local function reviewCatalog()
    local ids,seen={},{}
    local function queue(id)
        if type(id)~="number" or id<=0 or seen[id] then return end
        local e=catalog["i"..id]
        if not e or not e.orderable then
            ids[#ids+1]=id
            seen[id]=true
        end
    end
    for _,e in pairs(catalog) do queue(e.id) end
    for _,boardData in pairs(db.localBoards or {}) do
        for _,o in ipairs(boardData.orders or {}) do queue(o.itemID) end
    end
    local pos=1
    local function batch()
        for i=pos,math.min(pos+23,#ids) do readItem(ids[i]) end
        pos=pos+24
        if pos<=#ids then C_Timer.After(.05,batch) end
    end
    batch()
end
local function scanBags(bank)
    local bags=C_Container or {}
    local count=bags.GetContainerNumSlots or GetContainerNumSlots
    local link=bags.GetContainerItemLink or GetContainerItemLink
    if not count or not link then return end
    local function scan(bag)
        for slot=1,query(count,bag) or 0 do
            local item=link(bag,slot)
            if item then readItem(tonumber(item:match("item:(%d+)")),nil,nil,item) end
        end
    end
    local last=NUM_BAG_SLOTS or 4
    if bank then
        scan(-1)
        for bag=last+1,last+(NUM_BANKBAGSLOTS or 7) do scan(bag) end
    else
        for bag=0,last do scan(bag) end
    end
end
local book={change=0,waitingSpells={}}
function book.enchant(id,label,title,texture)
    local name,icon=spellInfo(id)
    local e=catalog["s"..id]
    name=title or name or (e and e.title)
    if name then
        addProfession(remember(id,name,texture or icon,true),"createdBy",label)
        book.waitingSpells[id]=nil
    elseif not book.waitingSpells[id] and C_Spell and C_Spell.RequestLoadSpellData then
        book.waitingSpells[id]=label
        query(C_Spell.RequestLoadSpellData,id)
    end
end
function book.directory()
    local key=net.data and net.tag or ("local:"..tostring(UnitGUID("player")))
    db.directories=db.directories or {}
    return net.ensure(db.directories,key,"directory/"..key)
end
-- A snapshot can survive logout even if its local spell data did not load.
-- Resolve missing names without modifying the snapshot or its B6 hash.
function book.restoreEnchants()
    local directory=book.directory()
    local todo,seen={},{}
    for _,trade in pairs(directory) do
        for id,r in pairs(trade.recipes) do
            if r.output==0 and not catalog["s"..id] and not seen[id] then
                todo[#todo+1]=id
                seen[id]=trade.label
            end
        end
    end
    local pos=1
    local function batch()
        if directory~=book.directory() then return end
        for i=pos,math.min(pos+19,#todo) do book.enchant(todo[i],seen[todo[i]]) end
        pos=pos+20
        if pos<=#todo then C_Timer.After(.1,batch) end
    end
    if #todo>0 then C_Timer.After(.1,batch) end
end
local function scanClassic()
    if not GetTradeSkillLine or not GetNumTradeSkills or not GetTradeSkillInfo then return end
    local ok,name,rank,cap=pcall(GetTradeSkillLine)
    local n=query(GetNumTradeSkills)
    if not ok or not name or name=="UNKNOWN" or not n or n<1 then return end
    local rows,ids={},{}
    for i=1,n do
        local title,kind=GetTradeSkillInfo(i)
        if title and kind~="header" and kind~="subheader" then
            local link=query(GetTradeSkillItemLink,i) or ""
            local spell=query(GetTradeSkillRecipeLink,i) or ""
            local item=tonumber(link:match("item:(%d+)"))
            local id=tonumber(spell:match("enchant:(%d+)") or spell:match("spell:(%d+)") or link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
            if not id and item then id=100000000+item end
            if id then
                local low,high
                if GetTradeSkillNumMade then low,high=GetTradeSkillNumMade(i) end
                local slots={}
                for j=1,query(GetTradeSkillNumReagents,i) or 0 do
                    local r=query(GetTradeSkillReagentItemLink,i,j) or ""
                    local _,_,amount=GetTradeSkillReagentInfo(i,j)
                    slots[j]={quantityRequired=amount,reagents={{itemID=tonumber(r:match("item:(%d+)"))}}}
                end
                rows[id]={name=title,learned=true,icon=query(GetTradeSkillIcon,i),
                    direct=link:match("enchant:%d+")~=nil or (name=="Enchanting" and link:match("spell:%d+")~=nil),
                    schematic={outputItemID=item,quantityMin=low,quantityMax=high,reagentSlotSchematics=slots}}
                ids[#ids+1]=id
            end
        end
    end
    return ids,{name=name,skillLevel=rank,maxSkillLevel=cap},rows
end
local function recipeData(spec,output)
    local r={output=output or 0,low=spec and spec.quantityMin or 0,high=spec and spec.quantityMax or 0,materials={}}
    for _,slot in ipairs(spec and spec.reagentSlotSchematics or {}) do
        if slot.required~=false then
            local choices=slot.reagents or {}
            local id=choices[1] and choices[1].itemID
            if #choices==1 and id and id>0 and (slot.quantityRequired or 0)>0 then
                r.materials[id]=(r.materials[id] or 0)+slot.quantityRequired
            else r.partial=true end
        end
    end
    return r
end
-- Some Classic clients expose direct enchants in the separate Craft window.
-- Ignore other craft lists (e.g. pet training) and tangible item outputs.
function book.scanCraft()
    local rows,ids={},{}
    for i=1,query(GetNumCrafts) or 0 do
        local title,_,kind=GetCraftInfo(i)
        local link=query(GetCraftItemLink,i) or ""
        local recipe=query(GetCraftRecipeLink,i) or link
        if title and kind~="header" and kind~="subheader" and not link:find("item:",1,true)
            and (title:match("^Enchant .+ %- .+") or link:match("enchant:%d+")) then
            local id=tonumber(recipe:match("enchant:(%d+)") or recipe:match("spell:(%d+)"))
            if not id then id=select(3,spellInfo(title)) end
            if id and not rows[id] then
                local slots={}
                for j=1,query(GetCraftNumReagents,i) or 0 do
                    local reagent=query(GetCraftReagentItemLink,i,j) or ""
                    local _,_,amount=GetCraftReagentInfo(i,j)
                    slots[j]={quantityRequired=amount,reagents={{itemID=tonumber(reagent:match("item:(%d+)"))}}}
                end
                rows[id]={name=title,learned=true,direct=true,icon=query(GetCraftIcon,i),
                    schematic={reagentSlotSchematics=slots}}
                ids[#ids+1]=id
            end
        end
    end
    return ids,{name="Enchanting"},rows
end
local scanRound=0
local function queueRecipes(craft)
    scanRound=scanRound+1
    local round=scanRound
    local api=C_TradeSkillUI or {}
    local function start()
        if round~=scanRound then return end
        local guid=UnitGUID("player")
        if not guid or query(api.IsDataSourceChanging) then scanStatus="not ready" return end
        local ids=query(api.GetAllRecipeIDs)
        local full=type(ids)=="table" and #ids>0
        if not full then ids=query(api.GetFilteredRecipeIDs) end
        local profession=query(api.GetBaseProfessionInfo) or query(api.GetChildProfessionInfo)
        local classic
        if craft then
            local ok,list,info,rows=pcall(book.scanCraft)
            if not ok or not list or #list==0 then return end
            ids,profession,classic,full=list,info,rows,false
        elseif type(ids)~="table" or #ids==0 then
            local ok,list,info,rows=pcall(scanClassic)
            if ok and list then ids,profession,classic=list,info,rows end
        end
        if type(ids)~="table" or #ids==0 then scanStatus="no recipe list" return end
        local label=profession and (profession.professionName or profession.name)
        if not label and GetTradeSkillLine then
            local ok,title,rank,cap=pcall(GetTradeSkillLine)
            if ok and title and title~="UNKNOWN" then
                profession,label={skillLevel=rank,maxSkillLevel=cap},title
            end
        end
        local own=not (query(api.IsTradeSkillLinked) or query(api.IsTradeSkillGuild)
            or query(api.IsTradeSkillNPCCrafting) or query(IsTradeSkillLinked))
        local known=db.learnedRecipes[guid] or {}
        if own then db.learnedRecipes[guid]=known end
        local pos,found,removed=1,{},{}
        local directory=book.directory()
        local function batch()
            if round~=scanRound or directory~=book.directory() then return end
            for i=pos,math.min(pos+23,#ids) do
                local id=ids[i]
                local recipe=classic and classic[id] or query(api.GetRecipeInfo,id)
                if recipe then
                    local spec=recipe.schematic or query(api.GetRecipeSchematic,id,false)
                    local output=spec and spec.outputItemID or recipe.outputItemID
                    local enchant=recipe.direct or (recipe.name and recipe.name:match("^Enchant .+ %- .+")) or
                        (Enum and Enum.TradeskillRecipeType and recipe.recipeType and
                            recipe.recipeType==Enum.TradeskillRecipeType.Enchant)
                    if output and output>0 then
                        readItem(output,"createdBy",label)
                    elseif enchant then
                        book.enchant(id,label,recipe.name,recipe.icon or recipe.iconID)
                    end
                    for _,slot in ipairs(spec and spec.reagentSlotSchematics or {}) do
                        for _,r in ipairs(slot.reagents or {}) do readItem(r.itemID,"usedBy",label) end
                    end
                    if own and type(recipe.learned)=="boolean" then
                        known[id]=recipe.learned and (output or true) or nil
                        if not recipe.learned then removed[id]=true
                        elseif (output and output>0) or enchant then
                            found[id]=recipeData(spec,output)
                            if found[id].output==0 then found[id].low,found[id].high=1,1 end
                            if not spec then found[id].partial=true full=false end
                        else full=false end
                    else full=false end
                else full=false end
            end
            pos=pos+24
            if pos<=#ids then C_Timer.After(.03,batch) return end
            local source=classic and "classic" or full and "all" or "filtered"
            scanStatus=(label or "recipes").." ("..#ids..", "..source..")"
            if own and label and label~="" and (next(found) or next(removed)) then
                local key=guid.."/"..label
                local old=directory[key]
                if not full and old then
                    for id,r in pairs(old.recipes) do
                        if not found[id] and not removed[id] then found[id]=r end
                    end
                end
                if old then
                    for id,r in pairs(found) do
                        local prev=old.recipes[id]
                        if r.partial and not next(r.materials) and prev and prev.output==r.output then found[id]=prev end
                    end
                end
                local trade={guid=guid,name=UnitName("player"),label=label,recipes=found,
                    rank=profession.skillLevel or 0,cap=profession.maxSkillLevel or 0,
                    at=now(),source=source}
                book.publish(directory,key,trade)
            end
        end
        batch()
    end
    C_Timer.After(.4,start)
end

-- Source hints only decorate items already known to the client. Broad trade
-- goods subclasses include finished products such as bars and cured hides.
local function gatheringSource(name,ids)
    for _,id in ipairs(ids) do gatheredBy[id]=name end
end
gatheringSource("Mining",{
    2770,2771,2772,2775,2776,3858,7911,10620,11370,2835,2836,2838,7912,12365})
gatheringSource("Skinning",{
    2934,2318,2319,4234,4304,8170,783,4232,4235,8169,8171,15417,15412,15414,15415,15416})
gatheringSource("Herbalism",{
    2447,765,2449,785,2450,2452,2453,3820,3821,3355,3369,3356,3357,3358,
    3818,3819,4625,8831,8836,8838,8839,8845,8846,13463,13464,13465,13466,13467,13468})
gatheringSource("Fishing",{
    6291,6303,6289,6361,6308,6362,6358,6359,8365,13754,13755,13756,13758,13759,13760,13888,13889,13893})

-- UALLF only translates Blizzard's own tooltip frames. Probe one idle item
-- at a time. Observe actual spell tooltips without taking over GameTooltip.
local uaNames=loc.names
function loc.enqueue(e)
    if not loc.enabled or not e or e.spellID or not e.orderable then return end
    local id=e.id
    if not id or uaNames[id] or loc.seen[id] then return end
    loc.seen[id]=true
    loc.queue[#loc.queue+1]=id
end
-- Guild titles belong to the sender. Resolve the receiver's name without
-- making an incoming item orderable or modifying the shared journal.
loc.waitingItems={}
function loc.clientName(id)
    local name=query((C_Item and C_Item.GetItemInfo) or GetItemInfo,id)
    if type(name)=="string" and name~="" then
        loc.waitingItems[id]=nil
        return name
    end
    if not loc.waitingItems[id] then
        loc.waitingItems[id]=true
        query(C_Item and C_Item.RequestLoadItemDataByID,id)
    end
end
function loc.display(o)
    local id=o.itemID or (type(o.id)=="number" and o.id)
    local spell=o.spellID
    local e=spell and catalog["s"..spell] or id and catalog["i"..id]
    local title=o.title or o.item or o.name
    if o.sample then return title end
    if e then loc.enqueue(e) end
    -- A recipe can carry only a short label ("Crusader"). Keep the full order title.
    if spell then return loc.spells[spell] or title end
    return (id and uaNames[id]) or (o.itemID and loc.clientName(id)) or (e and e.title) or title
end
function loc.start()
    if loc.started then return end
    loc.started=true
    loc.preference=db.language
    local api=C_AddOns or {}
    local loaded=query(api.IsAddOnLoaded or IsAddOnLoaded,"UALLF")
    local auto=GetLocale()=="ruRU" and "ruRU" or loaded and "ukUA" or "enUS"
    loc.mode=({enUS="enUS",ukUA="ukUA",ruRU="ruRU"})[db.language] or auto
    loc.dictionary()
    for k,v in pairs(B) do
        if type(v)=="string" then B[k]=T(v) end
    end
    for _,list in ipairs({B.columns,B.actions,B.secondary}) do
        for i,key in ipairs(list) do list[i]=T(key) end
    end
    if loc.mode~="ukUA" or not loaded then return end
    local ver=query(api.GetAddOnMetadata or GetAddOnMetadata,"UALLF","Version")
    local key=GetLocale().."/"..tostring(ver)
    local cache=db.uaCache
    if not ver or type(cache)~="table" or cache.key~=key or type(cache.items)~="table" or type(cache.spells)~="table" then
        cache={key=key,items={},spells={}}
        db.uaCache=cache
    end
    uaNames,loc.spells=cache.items,cache.spells
    loc.names=uaNames
    loc.enabled=true
    loc.next=GetTime()+2
    for _,e in pairs(catalog) do loc.enqueue(e) end
    local post=TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
    local kind=Enum and Enum.TooltipDataType and Enum.TooltipDataType.Spell
    if post and kind then
        pcall(post,kind,function(tip,info)
            if tip~=GameTooltip or not info then return end
            pcall(function()
                local id=info.id
                local e=type(id)=="number" and catalog["s"..id]
                if not e or loc.spells[id] then return end
                local s=GameTooltipTextLeft1:GetText()
                if s and #s<=320 and not s:find("[|%c]") and s:find("[\208\209\210]") and s~=e.title then
                    loc.spells[id]=s
                    loc.repaint=loc.repaint or GetTime()+.6
                    loc.translations=loc.translations+1
                end
            end)
        end)
    end
end


local specialCaps={["Є"]="є",["І"]="і",["Ї"]="ї",["Ґ"]="ґ",["Ё"]="ё"}
local function lowerCyrillic(c)
    local b=c:byte(2)
    if c:byte(1)==208 and b>=144 and b<=175 then
        return b<160 and string.char(208,b+32) or string.char(209,b-32)
    end
    return specialCaps[c] or c
end
local function searchLower(text)
    -- Lua 5.1 lower() can leave UTF-8 capitals unchanged.
    local ascii=text:gsub("[A-Z]",string.lower)
    return (ascii:gsub("[\208\210][\128-\191]",lowerCyrillic))
end
local uaPending={}
-- Active orders bypass the catalog backlog. Deduplicate by order and item,
-- independent of how often the board redraws or a batch is split.
loc.boardRoots,loc.priority,loc.misses={},{},{}
function loc.onBoard(o)
    if not loc.enabled or not o or o.sample or o.spellID or not B.columns[o.stage] then return end
    local id,root=o.itemID,o.root or o.id
    if type(id)~="number" or id<=0 or not root or uaNames[id] or loc.boardRoots[root]==id then return end
    loc.boardRoots[root]=id
    local miss=loc.misses[id]
    if not loc.priority[id] then
        loc.priority[id]={due=miss and miss.board and miss.after or 0}
    end
end
local function probeUA(id,quiet,job)
    if uaPending[id] then return end
    local tip=ItemRefTooltip
    if not tip or not (tip.SetItemByID or tip.SetHyperlink) then return say("ItemRefTooltip unavailable.") end
    if tip:IsShown() then return say("Close the item link tooltip first.") end
    if InCombatLockdown and InCombatLockdown() then return say("Try again after combat.") end
    if IsShiftKeyDown and IsShiftKeyDown() then return say("Release Shift and try again.") end
    local function read(linkHint)
        tip:SetOwner(UIParent,"ANCHOR_NONE")
        tip:ClearLines()
        if linkHint and tip.SetHyperlink then tip:SetHyperlink(linkHint)
        elseif tip.SetItemByID then tip:SetItemByID(id) else tip:SetHyperlink("item:"..id) end
        local _,link=tip:GetItem()
        local actual=link and tonumber(link:match("item:(%d+)"))
        if not actual and tip.GetTooltipData then
            local info=tip:GetTooltipData()
            actual=info and info.id
        end
        if actual~=id then return nil,"Tooltip item ID unavailable or mismatched." end
        local line=ItemRefTooltipTextLeft1:GetText()
        if not line or line=="" then return nil,"Tooltip title unavailable." end
        line=line:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        if #line<=320 and not line:find("[|%c]") then return line end
    end
    local tag="Item "..id.."  "
    local delays={.15,.35,.75,1.5,2.5}
    local tries=0
    local function attempt()
        tries=tries+1
        local function finish(message,reason)
            uaPending[id]=nil
            if loc.enabled then
                if uaNames[id] then
                    loc.misses[id]=nil
                elseif reason then
                    local due=GetTime()+30
                    loc.misses[id]={reason=reason,after=due,board=job~=nil}
                    if job and not job.retry then loc.priority[id]={due=due,retry=true} end
                end
            end
            if quiet then loc.busy=false else say(tag..message) end
        end
        local function retry(reason,kind)
            if not delays[tries] or not (C_Timer and C_Timer.After) then
                return finish(reason,kind or "tooltip")
            end
            C_Timer.After(delays[tries],attempt)
        end
        if tip:IsShown() or (InCombatLockdown and InCombatLockdown()) or (IsShiftKeyDown and IsShiftKeyDown()) then
            return retry("Tooltip busy, in combat or Shift held.")
        end
        local title,link=itemDetails(id)
        if not title then
            if tries==1 and C_Item and C_Item.RequestLoadItemDataByID then
                pcall(C_Item.RequestLoadItemDataByID,id)
            end
            local cached=catalog["i"..id]
            title=cached and cached.orderable and cached.title
            if not title then return retry("Item info unavailable after retries.","data") end
        end
        local ok,line,reason=pcall(read,tries>1 and (link or "item:"..id))
        tip:Hide()
        if not ok or not line then return retry(reason or "Tooltip read failed.") end
        if title==line or not line:find("[\208\209\210]") then
            if not quiet and tries<3 then return retry(title.."  (no translation)") end
            if not quiet then uaNames[id]=nil end
            return finish(title.."  (no translation)","untranslated")
        end
        local e=readItem(id)
        if e and uaNames[id]~=line then
            uaNames[id]=line
            loc.translations=loc.translations+1
            loc.repaint=loc.repaint or GetTime()+.6
        end
        finish(title.."  →  "..line..(e and "  [search]" or "  [display only]"),"data")
    end
    uaPending[id]=true
    attempt()
end
function loc.step(t)
    if not loc.enabled or loc.busy or t<loc.next then return end
    loc.next=t+.2
    local id,job
    for key,entry in pairs(loc.priority) do
        if entry.due<=t and not uaPending[key] then id,job=key,entry break end
    end
    if not job and not loc.queue[loc.head] then return end
    local tip=ItemRefTooltip
    if not tip or not (tip.SetItemByID or tip.SetHyperlink) then return end
    if tip:IsShown() or (InCombatLockdown and InCombatLockdown()) or (IsShiftKeyDown and IsShiftKeyDown()) then return end
    if job then
        loc.priority[id]=nil
        loc.seen[id]=true
    else
        id=loc.queue[loc.head]
        loc.head=loc.head+1
        if loc.head>#loc.queue then loc.queue,loc.head={},1 end
        if loc.misses[id] or loc.priority[id] or not catalog["i"..id] then return end
    end
    if not uaNames[id] and not uaPending[id] then
        loc.busy=true
        probeUA(id,true,job)
    end
end

local function itemSearch(f,name,qty,note,data,examples,warning)
    local menu=CreateFrame("Frame",nil,f)
    menu:SetPoint("TOPLEFT",name,"BOTTOMLEFT",-5,-1)
    menu:SetFrameLevel(f:GetFrameLevel()+8)
    menu:EnableMouse(true)
    fill(menu,.6,.43,.19,1)
    fill(menu,.075,.055,.035,1,1,"BORDER")
    local options,index,keys={}, {}, {}
    local indexed,picked,byTitle
    local function add(title,icon,id,spellID,profession)
        if not title or title=="" or title:find("|",1,true) then return end
        local label=title:lower()
        local key=label..(spellID and ("#"..spellID) or "")
        if not index[key] then keys[#keys+1]=key end
        if not index[key] or id or spellID then
            index[key]={title=title,icon=icon,id=id,spellID=spellID,profession=profession}
            local prev=byTitle[label]
            if prev==false or (prev and (prev.id or prev.spellID) and
                (prev.id~=id or prev.spellID~=spellID)) then
                byTitle[label]=false
            else byTitle[label]=index[key] end
        end
    end
    local function rebuild(seed)
        if seed then
            picked=seed.spellID and catalog["s"..seed.spellID] or seed.itemID and catalog["i"..seed.itemID] or nil
        end
        menu:Hide()
        index,keys,byTitle={},{},{}
        for _,o in ipairs(examples) do if not o.spellID then add(o.item,o.icon) end end
        if not db.preview.hidden then
            for _,e in ipairs(B.enchants) do
                local entry=B.demoEntry(e)
                entry.profession="Demo"
                local key=entry.title:lower()
                keys[#keys+1]=key
                index[key],byTitle[key]=entry,entry
            end
        end
        for _,o in ipairs(data.orders) do
            if (data~=net.data or net.owns(o)) and type(o.spellID)=="number" and o.spellID>0 then
                add(o.item,o.icon,nil,o.spellID)
            end
        end
        scanBags(false)
        for _,e in pairs(catalog) do
            if e.orderable or e.spellID then add(e.title,e.icon,e.id,e.spellID,professionLabel(e)) end
        end
        table.sort(keys)
        indexed=revision
    end
    local function choose(entry)
        picked=entry
        name:SetText(entry.title)
        menu:Hide()
        qty:SetFocus()
        qty:HighlightText()
    end
    local matches,offset,selected={},0,1
    local hovered
    local function leave()
        if hovered and GameTooltip:IsOwned(hovered) then GameTooltip:Hide() end
        hovered=nil
    end
    local function tooltip(b)
        local e=b.entry
        if not e then return end
        hovered=b
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        if e.id and GameTooltip.SetItemByID then GameTooltip:SetItemByID(e.id)
        elseif e.spellID and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(e.spellID)
        else GameTooltip:SetText(e.title) end
        GameTooltip:Show()
    end
    menu:SetScript("OnHide",leave)
    local counter=textAt(menu,"GameFontHighlightSmall",4,161,356,"RIGHT")
    local function paint()
        for i,b in ipairs(options) do
            local e=matches[offset+i]
            b.entry=e
            if e then
                b.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                b.label:SetText(loc.display(e))
                local profession=e.profession
                if e.spellID and byTitle[e.title:lower()]==false then profession="Spell #"..e.spellID end
                b.trade:SetText(profession or "")
                b.label:SetWidth(profession and (318-math.min(212,math.ceil(b.trade:GetStringWidth()))) or 326)
                if offset+i==selected then b.mark:Show() else b.mark:Hide() end
                b:Show()
            else b:Hide() end
        end
        if #matches>#options then
            counter:SetText((offset+1).."-"..(offset+#options).." / "..#matches)
            counter:Show()
        else counter:Hide() end
        menu:SetSize(367,math.min(#matches,#options)*26+4+(#matches>#options and 16 or 0))
        if hovered then tooltip(hovered) end
    end
    local function scroll(_,delta)
        offset=math.max(0,math.min(#matches-#options,offset-delta))
        selected=math.max(offset+1,math.min(selected,offset+#options))
        paint()
    end
    menu:EnableMouseWheel(true)
    menu:SetScript("OnMouseWheel",scroll)
    for i=1,6 do
        local b=CreateFrame("Button",nil,menu)
        b:SetPoint("TOPLEFT",2,-2-(i-1)*26)
        b:SetSize(363,26)
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetSize(22,22)
        b.icon:SetPoint("LEFT",3,0)
        b.label=textAt(b,"GameFontHighlight",32,6,326)
        b.trade=textAt(b,"GameFontNormalSmall",146,7,212,"RIGHT")
        b.mark=fill(b,1,.72,.2,.17,0,"BORDER")
        fill(b,1,.72,.2,.27,0,"HIGHLIGHT")
        b:SetScript("OnClick",function(self) choose(self.entry) end)
        b:SetScript("OnEnter",tooltip)
        b:SetScript("OnLeave",leave)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel",scroll)
        options[i]=b
    end
    local function suggest(self,user)
        if user then picked=nil end
        local q=searchLower(self:GetText()):match("^%s*(.-)%s*$")
        if not user or q=="" then menu:Hide() return end
        if indexed~=revision then rebuild() end
        local ranks={{},{},{},{}}
        local word=" "..q
        for _,key in ipairs(keys) do
            -- Search entries belong to this dialog, never to SavedVariables.
            -- A new tooltip translation updates one alias without a bag scan.
            local entry=index[key]
            entry.folded=entry.folded or searchLower(entry.title)
            local alias=entry.spellID and loc.spells[entry.spellID] or uaNames[entry.id]
            if alias~=entry.alias then
                entry.alias=alias
                entry.translated=alias and searchLower(alias)
            end
            local label=entry.translated
            local pos=label and label:find(q,1,true)
            if not pos then
                label=entry.folded
                pos=label:find(q,1,true)
            end
            if pos then
                local rank=label==q and 1 or pos==1 and 2 or label:find(word,1,true) and 3 or 4
                table.insert(ranks[rank],entry)
            end
        end
        matches,offset,selected={},0,1
        for _,rank in ipairs(ranks) do
            for _,entry in ipairs(rank) do matches[#matches+1]=entry end
        end
        if #matches==0 then menu:Hide() return end
        paint()
        menu:Show()
    end
    name:SetScript("OnTextChanged",suggest)
    name:SetScript("OnKeyDown",function(_,key)
        if not menu:IsShown() or (key~="UP" and key~="DOWN") then return end
        selected=math.max(1,math.min(#matches,selected+(key=="DOWN" and 1 or -1)))
        offset=math.max(0,math.min(selected-1,math.max(offset,selected-#options)))
        paint()
    end)
    name:SetScript("OnEnterPressed",function()
        if menu:IsShown() then choose(matches[selected]) else qty:SetFocus() end
    end)
    name:SetScript("OnEscapePressed",function()
        if menu:IsShown() then menu:Hide() else name:ClearFocus() end
    end)
    name:SetScript("OnTabPressed",function() menu:Hide() qty:SetFocus() qty:HighlightText() end)
    qty:SetScript("OnEditFocusGained",function() menu:Hide() end)
    note:SetScript("OnEditFocusGained",function() menu:Hide() end)
    name:SetScript("OnReceiveDrag",function()
        local cursor,id,link=GetCursorInfo()
        if cursor~="item" then return end
        local entry,reason=readItem(id,nil,nil,link)
        if not entry then
            menu:Hide()
            warning:SetText(reason or "Unknown item.")
            return
        end
        add(entry.title,entry.icon,id,nil,professionLabel(entry))
        choose(entry)
        ClearCursor()
    end)
    menu:Hide()
    return rebuild,function(item)
        if indexed and indexed~=revision then rebuild() end
        local label=item:lower()
        if picked and picked.title:lower()==label then return picked end
        local match=byTitle and byTitle[label]
        if match==false then return nil,T("Choose a matching suggestion.") end
        return match
    end,menu
end

-- Store total rewards as integer copper. The final unit carries any remainder.
local maxReward=9999999999
local function rewardShare(o,n)
    if not o.parts then return math.floor((o.reward or 0)*n/o.qty) end
    local sum=0
    for _,part in ipairs(o.parts) do
        local take=math.min(n,part.qty)
        sum=sum+rewardShare(part,take)
        n=n-take
        if n==0 then break end
    end
    return sum
end
local function money(copper)
    if not copper or copper==0 then return "0c" end
    if GetCoinTextureString and copper<=2147483647 then return GetCoinTextureString(copper,13) end
    return string.format("%dg %ds %dc",math.floor(copper/10000),math.floor(copper/100)%100,copper%100)
end
-- Compact, exact denominations. Leave the name all space not used by coins.
local function cardReward(card,copper,hasNote)
    local width=hasNote and 169 or 190
    local label=card.coin
    if not copper or copper<=0 then
        label:Hide()
        card.name:SetWidth(width)
        return
    end
    local parts={}
    local function add(n,metal)
        if n>0 then
            parts[#parts+1]=n.."|TInterface\\MoneyFrame\\UI-"..metal.."Icon:11:11|t"
        end
    end
    add(math.floor(copper/10000),"Gold")
    add(math.floor(copper/100)%100,"Silver")
    add(copper%100,"Copper")
    label:SetText(table.concat(parts," "))
    label:SetPoint("TOPRIGHT",hasNote and -24 or -6,-5)
    label:Show()
    card.name:SetWidth(math.max(24,width-math.ceil(label:GetStringWidth())-6))
end
local function sameRate(a,b)
    return (a.reward or 0)*b.qty==(b.reward or 0)*a.qty
end
-- Only the moved part changes stage. The original retains its clocks and ID.
local function movePart(store,o,forward,amount,stamp,actor)
    local list=store.orders
    if not amount or amount<1 or amount>o.qty or amount%1~=0 or
       (o.partial==false and amount~=o.qty) or not B.columns[o.stage] then return end
    local share=rewardShare(o,amount)
    local position,remaining
    for i,row in ipairs(list) do
        if row==o then position=i end
        if not forward and o.stage==2 and row.stage==1 and row.root==o.root
            and row.item==o.item and row.itemID==o.itemID and row.spellID==o.spellID
            and (not row.guild)==(not o.guild) and row.guildName==o.guildName
            and row.supply==o.supply and row.partial==o.partial and row.terms==o.terms and row.qty+amount<=9999
            and (row.reward or 0)+share<=maxReward then
            remaining=row
        end
    end
    if not position then return end
    -- A release restores the open balance of this specific order only.
    if remaining then
        remaining.reward=(remaining.reward or 0)+share
        o.reward=(o.reward or 0)-share
        remaining.qty=remaining.qty+amount
        if amount==o.qty then table.remove(list,position) else o.qty=o.qty-amount end
        return remaining
    end
    local moved=o
    if amount<o.qty then
        moved={}
        for k,v in pairs(o) do moved[k]=v end
        store.partSerial=(store.partSerial or 0)+1
        moved.id=o.root.."-P"..store.partSerial
        moved.additions=nil
        moved.qty=amount
        moved.reward=share
        o.reward=(o.reward or 0)-share
        o.qty=o.qty-amount
        table.insert(list,1,moved)
    end
    transition(moved,forward,stamp,actor)
    return moved
end

local function itemKey(o)
    if o.spellID then return "spell:"..o.spellID end
    if o.itemID then return "id:"..o.itemID end
    return "name:"..o.item:lower()
end

-- Preferences belong to the character, never to a replicated order.
local alerts={defaults={mode="off",TAKE=true,RELEASE=true,READY=true,extra=true,
    chat=true,sound=false,glow=true,known=false,banner=false},pending={}}
function alerts.options()
    local id=UnitGUID("player")
    db.notifications=db.notifications or {}
    local p=net.ensure(db.notifications,id,"notifications/"..id)
    for k,v in pairs(alerts.defaults) do if p[k]==nil then p[k]=v end end
    net.ensure(p,"excluded","notification filters")
    return p
end
function alerts.clear()
    alerts.last=nil
    alerts.nextSound=nil
    if minimapButton then minimapButton.alert:Hide() end
end
function alerts.deliver(p,message,test)
    if p.chat then say(message) end
    if p.sound and PlaySound and (test or GetTime()>=(alerts.nextSound or 0)) then
        alerts.nextSound=GetTime()+2
        query(PlaySound,(SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081,"SFX")
    end
    if p.glow and (test or not board or not board:IsShown() or not board.sideTabs.Orders.gold:IsShown()) then
        alerts.last=message
        if minimapButton then minimapButton.alert:Show() end
    end
end
function alerts.professions()
    local own={}
    for _,t in pairs(book.directory()) do
        if t.guid==UnitGUID("player") then own[t.label]=t end
    end
    return own
end
function alerts.matches(p,o)
    if p.mode=="matching" then
        for _,part in ipairs(net.data.orders) do
            if part.stage==2 and net.assigned(part) then
                if itemKey(part)==itemKey(o) then return true end
                if not part.spellID and not o.spellID and (not part.itemID or not o.itemID)
                    and part.item:lower()==o.item:lower() then return true end
            end
        end
    elseif p.mode=="professions" then
        local entry=catalog[o.spellID and "s"..o.spellID or "i"..(o.itemID or "")]
        -- Older and starter orders may carry only a display name.
        if not o.itemID and not o.spellID then
            local label=o.item:lower()
            for _,candidate in pairs(catalog) do
                if candidate.id and candidate.title and candidate.title:lower()==label then
                    if entry then return false end
                    entry=candidate
                end
            end
        end
        local item=o.itemID or (entry and entry.id)
        for label,t in pairs(alerts.professions()) do
            if not p.excluded[label] then
                if not p.known and entry and entry.createdBy and entry.createdBy[label] then return true end
                if o.spellID then
                    local r=t.recipes[o.spellID]
                    if r and r.output==0 then return true end
                elseif item then
                    for _,r in pairs(t.recipes) do if r.output==item then return true end end
                end
            end
        end
    end
end
-- A single non-interactive frame, independent of the board and the chat log.
function alerts.makeBanner()
    local f=CreateFrame("Frame","CraftsmensTerraceBanner",UIParent,BackdropTemplateMixin and "BackdropTemplate")
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(false)
    f:SetSize(370,76)
    f:SetPoint("BOTTOM",UIParent,"BOTTOM",0,UIParent:GetHeight()*.24)
    fill(f,.048,.029,.011,.97,6)
    parchment(f,7,.30)
    if f.SetBackdrop then
        f:SetBackdrop({edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",edgeSize=22})
        f:SetBackdropBorderColor(1,.78,.36,1)
    end
    strip(f,12,8,346,1,.82,.55,.16,"ARTWORK")
    strip(f,12,67,346,1,.55,.32,.09,"ARTWORK")
    local halo=f:CreateTexture(nil,"ARTWORK")
    halo:SetTexture("Interface\\Cooldown\\star4")
    halo:SetBlendMode("ADD")
    halo:SetVertexColor(1,.64,.14,.65)
    halo:SetSize(106,106)
    halo:SetPoint("CENTER",f,"LEFT",39,0)
    f.icon=inventorySlot(f,18,17,42)
    f.title=textAt(f,"GameFontNormal",70,13,282,"CENTER")
    f.item=textAt(f,"GameFontHighlight",70,31,282,"CENTER")
    f.detail=textAt(f,"GameFontNormalSmall",70,49,282,"CENTER")
    f:Hide()
    return f
end
function alerts.busy()
    return alerts.combat or (UnitAffectingCombat and UnitAffectingCombat("player"))
        or (InCombatLockdown and InCombatLockdown())
end
function alerts.reset()
    alerts.pending={}
    alerts.burst=nil
    alerts.active=nil
    alerts.resume=nil
    if alerts.frame then alerts.frame:Hide() end
end
function alerts.pause()
    if alerts.active then
        alerts.frame:Hide()
        alerts.active=nil
    end
    alerts.resume=GetTime()+1.5
end
-- Validate deferred notices against live rows. Each movement mints a new
-- token, so a released, completed or rolled-back part cannot trigger a toast.
function alerts.current(a,p)
    if a.test then return a.item,5 end
    local data=net.data
    local meta=data and data.versions[a.root]
    if not meta or not meta.active or meta.conflict then return end
    local work=a.kind=="CREATE" or a.kind=="EDIT"
    if work then
        if p.mode=="off" or meta.edit~=a.check or (a.kind=="EDIT" and not p.extra) then return end
    elseif not p[a.kind] then return end
    local item,n=nil,0
    for _,o in ipairs(data.orders) do
        if o.root==a.root then
            if work or a.kind=="RELEASE" then
                if o.stage==1 then item,n=o,n+o.qty end
            elseif o.stage==(a.kind=="TAKE" and 2 or 3) and o.crafterGUID==a.author
                and o.token and o.token:sub(1,#a.token)==a.token then
                item,n=o,n+o.qty
            end
        end
    end
    if item and (not work or alerts.matches(p,item)) then return item,n end
end
function alerts.message(a,item,n)
    if a.test then return T("Test notification").."  •  "..loc.display(item).." ×5" end
    local suffix="  (#G"..a.root:match("(%d+)$")..")"
    local work=a.kind=="CREATE" or a.kind=="EDIT"
    local verb=({CREATE="requested",EDIT="added",TAKE="took",RELEASE="released",READY="marked ready:"})[a.kind]
    local qty=(work or a.kind=="RELEASE") and a.amount or n
    return a.actor.." "..T(verb).." "..loc.display(item).." ×"..qty..
        (work and "  •  "..T("Open:").." "..n or "")..suffix
end
function alerts.step(t)
    if not alerts.active and not alerts.pending[1] then return end
    if alerts.busy() then alerts.pause() return end
    if alerts.resume and t<alerts.resume then return end
    local p=alerts.options()
    if alerts.active then
        local age=t-alerts.started
        if p.banner and age<5 then
            alerts.frame:SetAlpha(math.min(1,age/.25,(5-age)/.55))
            return
        end
        alerts.frame:Hide()
        alerts.active=nil
    end
    while alerts.pending[1] do
        if alerts.pending[1].after and alerts.pending[1].after>t then return end
        local a=table.remove(alerts.pending,1)
        local item,n=alerts.current(a,p)
        if item then
            -- Keep the first live notice immediate. Summarise the following
            -- burst only after checking which orders are still available.
            local summary
            if a.work and not a.delivered then
                local count=1
                for i=#alerts.pending,1,-1 do
                    local other=alerts.pending[i]
                    if other.work and other.actor==a.actor and not other.delivered then
                        table.remove(alerts.pending,i)
                        if alerts.current(other,p) then count=count+1 end
                    end
                end
                if count>1 then summary=T("New orders from %s: %d"):format(a.actor,count) end
            end
            if not a.delivered then
                alerts.deliver(p,summary or alerts.message(a,item,n),a.test)
                alerts.resume=t+.5
            end
            if a.banner and p.banner then
                local f=alerts.frame or alerts.makeBanner()
                alerts.frame,alerts.active,alerts.started=f,a,t
                f.icon:SetTexture(summary and emblem or orderIcon(item))
                f.title:SetText(T(a.test and "Test notification" or a.kind=="TAKE" and "Your order was taken"
                    or a.kind=="READY" and "Your order is ready" or "New work available"))
                f.item:SetText(summary or loc.display(item).." ×"..n)
                f.detail:SetText((a.test or summary) and "Craftsmen's Terrace" or a.actor.."   •   #G"..a.root:match("(%d+)$"))
                f:SetAlpha(.05)
                f:Show()
            end
            return
        end
    end
end
function alerts.send(p,e,item,amount,n)
    local test=not e
    local t=GetTime()
    local waiting=alerts.busy() or (alerts.resume and t<alerts.resume)
    local banner=p.banner and (test or e.kind~="RELEASE")
    if not banner and not p.chat and not p.glow and not p.sound then return end
    local work=e and (e.kind=="CREATE" or e.kind=="EDIT")
    local after
    if work then
        if alerts.burst and alerts.burst.actor==e.actor and alerts.burst.untilTime>t then
            waiting=true
            after=math.min(t+1.5,alerts.burst.start+6)
            for _,notice in ipairs(alerts.pending) do
                if notice.after and notice.actor==e.actor then notice.after=after end
            end
            alerts.burst.untilTime=after
        else
            alerts.burst={start=t,actor=e.actor,untilTime=t+1.5}
        end
    end
    local a={test=test,amount=amount,banner=banner,delivered=not waiting,work=work,after=after}
    if test then a.item=item
    else
        a.root,a.actor,a.author,a.kind,a.token,a.check=e.root,e.actor,e.author,e.kind,e.id..".",e.check
    end
    if not waiting then alerts.deliver(p,alerts.message(a,item,n),test) end
    if not waiting and not banner then return end
    local q=alerts.pending
    if #q>=12 then
        local drop
        for i,v in ipairs(q) do if v.work then drop=i break end end
        if work and not drop then return end
        table.remove(q,drop or 1)
    end
    if work then q[#q+1]=a
    else
        local i=1
        while q[i] and not q[i].work do i=i+1 end
        table.insert(q,i,a)
    end
    alerts.step(t)
end
function alerts.live(e,meta,applied)
    local p=alerts.options()
    local kind=e.kind
    if kind=="CREATE" or kind=="EDIT" then
        if p.mode=="off" or meta.ownerGUID~=e.author or #e.rows~=1 then return end
        local o=e.rows[1]
        local delta=o.qty-e.before
        if o.stage~=1 or delta<=0 or (kind=="EDIT" and not p.extra) or not alerts.matches(p,o) then return end
        local available=0
        for _,part in ipairs(net.data.orders) do
            if part.root==e.root and part.stage==1 then available=available+part.qty end
        end
        if available>0 then
            alerts.send(p,e,o,delta,available)
        end
    elseif meta.ownerGUID==UnitGUID("player") and p[kind] then
        if kind~="TAKE" and kind~="RELEASE" and kind~="READY" then return end
        for _,o in ipairs(net.data.orders) do
            if o.root==e.root then
                alerts.send(p,e,o,applied,applied)
                return
            end
        end
    end
end

-- Work cards are disposable views. Only their constituent records enter SavedVariables.
local function sameWork(a,b)
    return a.root==b.root and a.stage==b.stage and a.customer==b.customer
        and a.crafterGUID==b.crafterGUID and a.crafter==b.crafter and itemKey(a)==itemKey(b) and a.terms==b.terms
        and a.supply==b.supply and (a.partial~=false)==(b.partial~=false)
        and (not a.guild)==(not b.guild) and a.guildName==b.guildName and (not a.sample)==(not b.sample)
end
local function oldestFirst(a,b)
    local ta,tb=a.ready or a.accepted or a.posted,b.ready or b.accepted or b.posted
    if ta~=tb then return ta<tb end
    if a.accepted and b.accepted and a.accepted~=b.accepted then return a.accepted<b.accepted end
    local sa,sb=tonumber(a.id:match("%-P(%d+)$")) or 0,tonumber(b.id:match("%-P(%d+)$")) or 0
    if sa~=sb then return sa<sb end
    return a.id<b.id
end

local function moveQuantity(store,order,forward,amount,actor)
    local stamp=now()
    if not order.parts then return movePart(store,order,forward,amount,stamp,actor) end
    if not amount or amount%1~=0 or amount<1 or amount>order.qty
        or (order.partial==false and amount~=order.qty) then return end
    -- Validate the entire selection before applying any part of a FIFO move.
    local live,total={},0
    for _,row in ipairs(store.orders) do live[row]=true end
    for _,part in ipairs(order.parts) do
        if not live[part] or not sameWork(order,part) or part.qty<1 then return end
        total=total+part.qty
    end
    if total~=order.qty then return end
    local moved
    for _,part in ipairs(order.parts) do
        local take=math.min(amount,part.qty)
        moved=movePart(store,part,forward,take,stamp,actor)
        amount=amount-take
        if amount==0 then break end
    end
    return moved
end

-- B6 replicates an event journal. Replay only the affected order on changes.
do
    local data,scope,me,guid
    local queue,packets,cooldown
    local serial,nextSend,nextCheck=0,0,0
    local waiting,packetPrefix
    local mismatch,authors,live,archived,bytes,replica,closed
    local maxBody,fragmentSize=46080,168
    local budget,cleanupAt={},0
    net.limits={journal=16*1024*1024,events=100000,root=2048,orphans=512,
        profiles=4096,perOwner=32,recipes=200000}
    local usage={}
    function net.refused(reason)
        usage.refused=(usage.refused or 0)+1
        last="B6: "..reason
        if usage.refused==1 then say(last.." Check Diagnostics.") end
        return false
    end
    local limited,invalid,expired=0,0,0
    function net.clearStats()
        limited,invalid,expired=0,0,0
        usage.refused=0
    end
    function net.stats()
        if not data then return "Journal unavailable" end
        return string.format("Journal bodies = %.1f KiB   Held = %d   Refused = %d   Orphans = %d   Archived = %d   Queue = %d\nB6 pending = %d   Limited = %d   Invalid = %d   Expired = %d",
            bytes/1024,countKeys(data.held),usage.refused or 0,usage.orphans,archived,#queue,countKeys(packets),limited,invalid,expired)
            ..string.format("\nEvents = %d   Remote profiles = %d   Recipes = %d",usage.events,usage.profiles,usage.recipes)
    end
    -- Legacy discovery replies have no GUID. Only use an unambiguous
    -- short name for an advisory label, never for access checks.
    function net.discovery(sender,protocol,version)
        if not data then return end
        local name=sender:match("^([^%s%-]+)")
        if not name then return end
        mismatch[name]=protocol~="6" and {version=version,expires=GetTime()+90} or nil
    end
    function net.mismatch(o)
        if not data or not o.customerGUID or authors[o.customer]~=o.customerGUID then return end
        local entry=mismatch[o.customer]
        if entry and entry.expires>GetTime() and (live[o.customerGUID] or 0)<=GetTime() then
            return entry.version
        end
    end
    local function identity()
        if not registered then net.reason="Prefix unavailable" return end
        if not IsInGuild() then net.reason="No guild" return end
        local name=GetGuildInfo and GetGuildInfo("player")
        if not name or name=="" then net.reason="Waiting for guild name" return end
        if not (UnitGUID and UnitGUID("player") and UnitName and UnitName("player")) then
            net.reason="Waiting for character" return
        end
        -- Forever can hide the realm or put guildmates on different servers.
        -- GUILD provides routing. Only local storage needs the character GUID.
        return "Forever/"..name
    end
    local function enc(v)
        return (tostring(v or ""):gsub("[^A-Za-z0-9 %._%-]",function(c) return string.format("%%%02X",c:byte()) end))
    end
    -- B6 sends ordinary spaces literally. Reserve escaped spaces in comments
    -- for line breaks so older readers still display the complete text.
    local function encodeComment(text)
        return (enc(text):gsub("%%0A","%%20"))
    end
    local function dec(v,max,multiline)
        local s=v:gsub("%%(%x%x)",function(h)
            if multiline and h=="20" then return "\n" end
            return string.char(tonumber(h,16))
        end)
        assert(#s<=max and ((multiline and plainComment(s)) or not s:find("[|%c]")))
        return s
    end
    local function split(s)
        local fields={}
        for v in (s.."~"):gmatch("([^~]*)~") do fields[#fields+1]=v end
        return fields
    end
    local function number(s,min,max)
        local n=tonumber(s)
        assert(n and n%1==0 and n>=min and n<=max)
        return n
    end
    local function rootOK(root)
        return root and #root<=72 and root:match("^[%w%-]+%.%d+%.%d+$")
    end
    -- The guild channel routes messages. This extra tag rejects stale packets
    -- across guild switches, including messages that were waiting to be sent.
    local function tag(s)
        local h=0
        for i=1,#s do h=(h*131+s:byte(i))%2147483647 end
        return tostring(h)
    end
    -- Two small rolling checksums for accidental divergence, not authentication.
    local function checksumRange(body,first,last,a,b)
        for i=first,last do
            local n=body:byte(i)
            a=(a*131+n)%2147483647
            b=(b*257+n)%2147483629
        end
        return a,b
    end
    local function checksum(body)
        return string.format("%08x%08x",checksumRange(body,1,#body,0,7))
    end
    local function emit(body,key)
        if not data or #body>maxBody then return false end
        if key then
            for i=#queue,1,-1 do
                if queue[i].key==key and queue[i].pos==1 then table.remove(queue,i) end
            end
        end
        local kind=body:sub(1,1)
        -- Leave room for player actions even during a large journal repair.
        if #queue>=150 or (#queue>=120 and kind~="E") or (#queue>=100 and kind=="V") then return false end
        serial=serial+1
        local background=kind=="J" or kind=="F" or kind=="P"
        if background and #queue>=60 then return false end
        local priority=kind=="E" and 1 or background and 3 or 2
        local q={body=body,key=key,pos=1,id=packetPrefix..serial,n=math.ceil(#body/fragmentSize),priority=priority}
        local pos=#queue+1
        while pos>1 and queue[pos-1].priority>priority do pos=pos-1 end
        table.insert(queue,pos,q)
        return q
    end
    -- Profession snapshots are independent of the order journal. Send IDs
    -- and counts only. Item names, icons and binding rules come from the client.
    -- A dash cannot be a character name. Older B6 readers accept it as
    -- a placeholder. The GUID remains the stable profile key for deduplication.
    local function packTrade(t)
        local rows={}
        for id,r in pairs(t.recipes) do
            local parts={}
            for item,count in pairs(r.materials) do parts[#parts+1]=item..":"..count end
            table.sort(parts)
            rows[#rows+1]=table.concat({id,r.output,r.low,r.high,r.partial and 1 or 0,table.concat(parts,",")},":")
        end
        table.sort(rows)
        local hidden=t.name=="-"
        return table.concat({enc(t.name),hidden and 0 or t.rank,hidden and 0 or t.cap,t.source,table.concat(rows,";")},"~")
    end
    local function offerTrades(single)
        if not data then return end
        local rows,page={"J"},1
        local function flush()
            if #rows>1 then emit(table.concat(rows,"~"),"J"..(single or "")..":"..page) end
            rows,page={"J"},page+1
        end
        for key,t in pairs(book.directory()) do
            if not single or key==single then
                rows[#rows+1]=enc(key)
                rows[#rows+1]=t.at
                rows[#rows+1]=t.hash
                if #rows>=97 then flush() end
            end
        end
        flush()
    end
    function book.sendTrade(key,t)
        return emit(table.concat({"P",enc(key),t.at,t.hash,packTrade(t)},"~"),"P"..key)
    end
    function book.visibility(broadcast)
        local id=UnitGUID("player")
        local name=alerts.options().anonymous and "-" or UnitName("player")
        if not id or not name then return end
        for key,t in pairs(book.directory()) do
            if t.guid==id and t.name~=name then
                t.name=name
                t.at=math.max(now(),t.at+1)
                t.hash=checksum(packTrade(t))
                book.change=book.change+1
                if broadcast and data then
                    -- Stop sending even partially queued versions of this profile.
                    for i=#queue,1,-1 do
                        if queue[i].key=="P"..key then table.remove(queue,i) end
                    end
                    if not book.sendTrade(key,t) then offerTrades(key) end
                end
            end
        end
    end
    function book.publish(directory,key,t)
        if alerts.options().anonymous then t.name="-" end
        local old=directory[key]
        local packed=packTrade(t)
        t.hash=checksum(packed)
        if #packed+#enc(key)+40>maxBody then scanStatus="Profile too large to share: "..t.label end
        if old and old.hash==t.hash then book.change=book.change+1 return end
        t.at=math.max(t.at,old and old.at+1 or 0)
        directory[key]=t
        book.change=book.change+1
        offerTrades(key)
    end
    function book.active(id)
        return id==UnitGUID("player") or (live and (live[id] or 0)>GetTime())
    end
    local function unpackTrade(f)
        local owner,label=dec(f[2],128):match("^([%w%-]+)/(.+)$")
        assert(owner and #owner<=32 and #label<=80)
        local t={guid=owner,label=label,at=number(f[3],1,now()+300),hash=f[4],
            name=dec(f[5],64),rank=number(f[6],0,9999),cap=number(f[7],0,9999),
            source=f[8],recipes={}}
        assert(t.name~="" and (t.source=="classic" or t.source=="filtered" or t.source=="all"))
        for row in f[9]:gmatch("[^;]+") do
            local id,out,low,high,partial,list=row:match("^(%d+):(%d+):(%d+):(%d+):([01]):(.*)$")
            local r={output=number(out,0,99999999),low=number(low,0,9999),high=number(high,0,9999),
                materials={},partial=partial=="1"}
            for token in list:gmatch("[^,]+") do
                local item,count=token:match("^(%d+):(%d+)$")
                r.materials[number(item,1,99999999)]=number(count,1,9999)
            end
            t.recipes[number(id,1,199999999)]=r
        end
        assert(checksum(packTrade(t))==t.hash)
        return t
    end
    local function tradePacket(peer,f)
        local directory=book.directory()
        if f[1]=="J" and #f%3==1 then
            for i=2,#f,3 do
                local key=dec(f[i],128)
                local owner=key:match("^([%w%-]+)/")
                local old=directory[key]
                local at=number(f[i+1],1,now()+300)
                if owner and owner~=guid and (not old or at>old.at or (at==old.at and f[i+2]>old.hash)) then
                    local k="F"..key
                    if not cooldown[k] or cooldown[k]<GetTime() then
                        if emit("F~"..peer.."~"..f[i],k) then cooldown[k]=GetTime()+20 end
                    end
                end
            end
        elseif f[1]=="F" and #f==3 and f[2]==guid then
            local key=dec(f[3],128)
            local t=directory[key]
            if t then book.sendTrade(key,t) end
        elseif f[1]=="P" and #f==9 then
            local key=dec(f[2],128)
            local t=unpackTrade(f)
            local old=directory[key]
            if t.guid==guid or (old and (old.at>t.at or (old.at==t.at and old.hash>=t.hash))) then return end
            local delta=countKeys(t.recipes)-(old and countKeys(old.recipes) or 0)
            if (delta>0 and usage.recipes+delta>net.limits.recipes) or
               (not old and (usage.profiles>=net.limits.profiles or (usage.owners[t.guid] or 0)>=net.limits.perOwner)) then
                return net.refused("Profile budget reached")
            end
            usage.recipes=usage.recipes+delta
            if not old then
                usage.profiles=usage.profiles+1
                usage.owners[t.guid]=(usage.owners[t.guid] or 0)+1
            end
            directory[key]=t
            cooldown["F"..key]=nil
            book.change=book.change+1
            local items={}
            for id,r in pairs(t.recipes) do
                if r.output>0 then items[#items+1]={r.output,"createdBy"}
                else
                    book.enchant(id,t.label)
                end
                for item in pairs(r.materials) do items[#items+1]={item,"usedBy"} end
            end
            local pos=1
            local function batch()
                if directory~=book.directory() then return end
                for i=pos,math.min(pos+19,#items) do readItem(items[i][1],items[i][2],t.label) end
                pos=pos+20
                if pos<=#items then C_Timer.After(.1,batch) end
            end
            batch()
        end
    end

    -- Optional B6 attestations. Only matching, recent observations in this
    -- session count. Persist the date for display, never the trust level.
    local evidence,ttl={},90
    -- Priority is a local presentation decision. Never rewrite B6 signatures
    -- or replay results based on the receiving client's roster.
    local roster,proof=nil,{}
    function net.invalidateRanks()
        roster=nil
        net.rankDirty=true
    end
    function net.readRanks()
        local members,short,full,ranks={},{},{},{}
        local flags=C_GuildInfo and C_GuildInfo.GuildControlGetRankFlags
        local function bind(map,name,id)
            if map[name]==nil then map[name]=id elseif map[name]~=id then map[name]=false end
        end
        for i=1,GetNumGuildMembers() do
            local name,_,rank,_,_,_,_,_,_,_,_,_,_,_,_,_,id=GetGuildRosterInfo(i)
            if type(name)=="string" and type(id)=="string" and id~="" then
                local base=name:match("^[^-]+")
                local allowed=false
                if type(rank)=="number" and rank>=0 then
                    if ranks[rank]==nil then
                        local ok,p=pcall(flags,rank+1)
                        ranks[rank]=rank==0 or (ok and type(p)=="table" and p[4]==true)
                    end
                    allowed=ranks[rank]
                end
                bind(short,base,id)
                bind(full,name,id)
                members[id]={name=name,base=base,allowed=allowed}
            end
        end
        return {members=members,short=short,full=full}
    end
    -- false = contradictory/ambiguous, nil = roster not available yet.
    -- A roster match identifies the transport peer, never a relayed author.
    function net.binding(sender,peer)
        if roster==nil then
            local ok,list=pcall(net.readRanks)
            roster=ok and list or false
        end
        if not roster then return nil end
        local base=sender:match("^[^-]+")
        local known=roster.full[sender]
        if sender==base then known=roster.short[base] end
        if known~=nil then return known==peer end
        local member=roster.members[peer]
        if member then
            return member.name==base and roster.short[base]==peer
        end
        if roster.short[base]~=nil then return false end
    end
    function net.priority(o)
        if not o.guild then return false end
        if not data or o.sample then return true end
        if o.members then return net.priority(o.members[1]) end
        local meta=data.versions[o.root]
        if not meta or meta.conflict or meta.owner~=o.customer or meta.ownerGUID~=o.customerGUID then return false end
        if net.owns(o) then return officerAccess() end
        local seen=proof[o.root]
        if not seen or seen.edit~=meta.edit then return false end
        if not net.binding(seen.sender,o.customerGUID) then return false end
        local m=roster.members[o.customerGUID]
        if not m or not m.allowed or m.base~=o.customer then return false end
        if seen.sender:find("-",1,true) then return m.name==seen.sender end
        return seen.sender==m.base and roster.short[m.base]==o.customerGUID
    end
    local function advertise(root,subset)
        local rows,page={"V",now()},0
        local function flush()
            if #rows==2 then return end
            page=page+1
            local key=not subset and ("V"..(root or "")..":"..page)
            emit(table.concat(rows,"~"),key)
            rows={"V",now()}
        end
        local function add(id,meta)
            if meta and (meta.active or root) then
                rows[#rows+1]=id
                rows[#rows+1]=meta.check
                if #rows>=66 then flush() end
            end
        end
        if root and closed[root] then
            -- Warn an outdated replica even if it missed the closing event.
            add(root,{check="closed"})
        elseif root then add(root,data.versions[root])
        elseif subset then for id in pairs(subset) do add(id,data.versions[id]) end
        else
            -- Owners attest individually. Replicas already announce a digest
            -- covering the entire journal in their periodic H/M message.
            for id,meta in pairs(data.versions) do
                if meta.ownerGUID==guid then add(id,meta) end
            end
        end
        flush()
    end
    local function observe(sender,f,channelName)
        local at=number(f[2],1,9999999999)
        if at>now()+5 or now()-at>=ttl then return end
        for i=3,#f,2 do
            local root=f[i]
            local meta=data.versions[root]
            if meta and meta.active then
                local seen=evidence[root] or {}
                evidence[root]=seen
                if sender==meta.ownerGUID then
                    if at>=(seen.at or 0) then
                        seen.at=at
                        seen.match=f[i+1]==meta.check
                        local prior=proof[root]
                        if seen.match and channelName:match("^[^-]+")==meta.owner
                            and (not prior or prior.sender~=channelName or prior.edit~=meta.edit) then
                            proof[root]={sender=channelName,edit=meta.edit}
                            net.rankDirty=true
                        end
                        seen.witnessed=seen.match
                        if seen.match then data.verified[root]=at end
                    end
                elseif at>=(seen.peer or 0) then
                    if f[i+1]==meta.check then
                        seen.peer,seen.sender=at,sender
                    elseif seen.sender==sender then
                        seen.peer,seen.sender=nil,nil
                    end
                end
            end
        end
    end
    function net.trust(o)
        if not data or o.sample or not o.root then return end
        if data.versions[o.root] and data.versions[o.root].conflict then return "Conflict" end
        if net.owns(o) then return "Your order" end
        local seen=evidence[o.root]
        local t=now()
        if seen and seen.match==false then return "Conflict" end
        if net.mismatch(o) then return "Version mismatch" end
        if seen and seen.at and t-seen.at<ttl then
            return "Verified"
        elseif seen and seen.witnessed then return "Witnessed"
        elseif seen and seen.peer and t-seen.peer<ttl then return "Replicated" end
        if replica and replica.peer~=o.customerGUID and replica.expires>GetTime() then return "Replicated" end
        return "Unverified"
    end
    function net.lastCheck(o)
        local at=data and data.verified[o.root]
        return at and ("Last customer match: "..duration(math.max(0,now()-at)).." ago") or "No previous customer match"
    end
    local function snapshot(root,only,before,previousReward,notes)
        local out={before or 0}
        for _,o in ipairs(only and {only} or data.orders) do
            if o.root==root and o.stage<=3 and (not only or only==o) then
                local icon=o.icon
                if type(icon)~="number" and not (type(icon)=="string" and icon:match("^Interface\\Icons\\[%w_]+$")) then icon="" end
                out[#out+1]=table.concat({"P",o.id:sub(#root+1),o.stage,o.qty,o.posted,
                    o.opened or "",o.accepted or "",o.ready or "",enc(o.crafter),
                    o.guild and 1 or 0,o.partial==false and 0 or 1,o.itemID or "",o.spellID or "",
                    enc(icon),enc(o.item),o.token or ("base"..o.id:sub(#root+1))},"~")
            end
        end
        if #out>1 then
            -- B6 readers display this reserved record as a plain comment.
            -- New readers keep it separate from editable customer notes.
            if only and only.supply then
                out[#out+1]="C~1~1~"..encodeComment(only.supply)
            end
            for _,c in ipairs(notes or data.comments[root] or {}) do
                out[#out+1]=table.concat({"C",c.at,c.qty,encodeComment(c.text)},"~")
            end
            local done,cancel=0,0
            for _,o in ipairs(data.orders) do
                if not only and o.root==root then
                    if o.stage==5 then done=done+o.qty elseif o.stage==6 then cancel=cancel+o.qty end
                end
            end
            out[#out+1]="T~"..done.."~"..cancel
            local reward=only and only.reward or 0
            if reward>0 or (previousReward or 0)>0 then
                out[#out+1]="V~"..reward.."~"..(previousReward or 0)
            end
        end
        return table.concat(out,"~")
    end
    local function decodeRows(root,sender,f,i)
        local rows,comments,seen={}, {},{}
        while f[i]=="P" do
            local suffix=f[i+1]
            assert(suffix=="" or suffix:match("^%-P%d+$"))
            assert(not seen[suffix] and #suffix<=16)
            seen[suffix]=true
            local o={root=root,id=root..suffix,customer=sender,
                stage=number(f[i+2],1,3),qty=number(f[i+3],1,9999),posted=number(f[i+4],1,9999999999),
                guild=f[i+9]=="1" or nil,partial=f[i+10]=="1",item=dec(f[i+14],320)}
            assert(o.item~="")
            if o.guild then o.guildName=GetGuildInfo("player") end
            if f[i+5]~="" then o.opened=number(f[i+5],1,9999999999) end
            if o.stage>=2 then
                o.accepted=number(f[i+6],1,9999999999)
                o.crafter=dec(f[i+8],64)
                assert(o.crafter~="")
            end
            if o.stage==3 then o.ready=number(f[i+7],1,9999999999) end
            if f[i+11]~="" then o.itemID=number(f[i+11],1,99999999) end
            if f[i+12]~="" then o.spellID=number(f[i+12],1,99999999) end
            local icon=dec(f[i+13],128)
            if icon:match("^Interface\\Icons\\[%w_]+$") then o.icon=icon
            elseif icon~="" then o.icon=number(icon,1,99999999) end
            rows[#rows+1]=o
            o.token=f[i+15]
            assert(#o.token<=90 and o.token:match("^[%w%.%-]+$"))
            i=i+16
        end
        while f[i]=="C" do
            local c={at=number(f[i+1],1,9999999999),qty=number(f[i+2],1,999999999),
                text=dec(f[i+3],480,true)}
            if c.at==1 and c.qty==1 and #rows==1 and not rows[1].supply and book.unpackSupply(c.text) then
                rows[1].supply=c.text
            else comments[#comments+1]=c end
            i=i+4
        end
        assert(#rows>0 and f[i]=="T")
        local previousReward=0
        -- Older journal entries omit the reward extension.
        if f[i+3]=="V" then
            assert(#rows==1 and rows[1].stage==1 and #f==i+5)
            rows[1].reward=number(f[i+4],0,maxReward)
            previousReward=number(f[i+5],0,maxReward)
        else assert(#f==i+2) end
        for k=1,2 do
            local n=number(f[i+k],0,999999999)
            if n>0 then rows[#rows+1]={root=root,id=root.."-T"..k,stage=k+4,qty=n,customer=sender} end
        end
        return rows,comments,previousReward
    end
    function net.owns(o)
        if o.customerGUID then return o.customerGUID==guid end
        return o.customer==UnitName("player")
    end
    function net.assigned(o)
        if o.crafterGUID then return o.crafterGUID==guid end
        return o.crafter==UnitName("player")
    end
    function net.can(o,forward,actor,author)
        if not data or o.sample then return true end
        author=author or guid
        local owner=o.customerGUID==author
        -- Imported B2 assignments predate GUIDs. Bind on first action.
        local worker=o.crafterGUID==author or (not o.crafterGUID and o.crafter==(actor or me))
        if o.stage==1 then return forward or owner end
        if o.stage==2 then return worker end
        if o.stage==3 then return (forward and owner) or (not forward and worker) end
        return false
    end
    function net.valid(o)
        if not data or o.sample then return true end
        local meta=data.versions[o.root]
        return meta and meta.rev==o.rev and meta.active and scope==identity()
    end
    -- Every login has its own sequence. Journal keys also identify the payload.
    local history,results,claims,repair,sequence,session
    local keys,digest,conflicts
    local function parse(body)
        local f=split(body)
        local source,seq,root=f[2],number(f[3],1,999999999),f[4]
        assert(source:match("^[A-Za-z0-9%-]+$") and #source<=60 and rootOK(root))
        local actor=dec(f[5],64)
        assert(actor~="" and not actor:find("%s"))
        local author=assert(source:match("^(.+)%-%d+$"))
        local e={source=source,author=author,seq=seq,id=source.."."..seq,root=root,actor=actor,
            at=number(f[6],1,now()+300),clock=number(f[7],0,999999999),kind=f[8],body=body}
        if e.kind=="CREATE" or e.kind=="EDIT" then
            assert(root:match("^([%w%-]+)%.")==author)
            e.before=number(f[9],0,9999)
            e.rows,e.comments,e.previousReward=decodeRows(root,actor,f,10)
            for _,row in ipairs(e.rows) do
                assert(not (row.itemID and row.spellID))
                for _,field in ipairs({"posted","opened","accepted","ready"}) do
                    if row[field] then assert(row[field]<=e.at+300) end
                end
                row.customerGUID=author
            end
            for _,note in ipairs(e.comments) do assert(note.at<=e.at+300) end
            assert(#e.rows>0)
            if e.kind=="EDIT" then assert(#e.rows==1 and e.rows[1].stage==1) end
        else
            local stage,forward=1,true
            if e.kind=="RELEASE" then stage,forward=2,false
            elseif e.kind=="READY" then stage=2
            elseif e.kind=="BACK" then stage,forward=3,false
            elseif e.kind=="COMPLETE" then stage=3
            elseif e.kind=="CANCEL" then forward=false
            else assert(e.kind=="TAKE") end
            e.stage,e.forward=stage,forward
            e.amount=number(f[9],1,9999)
            e.key=dec(f[10],360)
            assert(#f>=12 and #f%2==0)
            e.picks={}
            local total=0
            for i=11,#f,2 do
                local n=number(f[i+1],1,9999)
                assert(#f[i]<=90 and f[i]:match("^[%w%.%-]+$"))
                e.picks[#e.picks+1]={token=f[i],qty=n}
                total=total+n
            end
            assert(total==e.amount)
        end
        return e
    end
    local function copy(o)
        local row={}
        for k,v in pairs(o) do row[k]=v end
        return row
    end
    local function signature(o)
        return itemKey(o)..(o.guild and ":G" or ":P")
    end
    local function offer(o)
        return signature(o)..(o.terms and (":"..o.terms) or "")
    end
    local function earlier(a,b)
        if a.at~=b.at then return a.at<b.at end
        if a.clock~=b.clock then return a.clock<b.clock end
        if a.id~=b.id then return a.id<b.id end
        return a.check<b.check
    end
    local function edit(state,e)
        local draft=e.rows[1]
        local target
        for _,row in ipairs(state.orders) do
            if row.stage==1 and row.token==draft.token then target=row break end
        end
        -- An edit changes the requested total by a delta. A concurrent take
        -- has already spent part of the open balance and must not recreate it.
        local delta=draft.qty-e.before
        local payment=(draft.reward or 0)-e.previousReward
        if target then
            if signature(target)~=signature(draft) and #state.orders>1 then return false end
            local qty=target.qty+delta
            local reward=(target.reward or 0)+payment
            if qty<=0 or qty>9999 or reward<0 or reward>maxReward then return false end
            for i,row in ipairs(state.orders) do
                if row==target then
                    state.orders[i]=copy(draft)
                    state.orders[i].qty=qty
                    state.orders[i].reward=reward
                    -- A stale claim must not silently accept a different price.
                    state.orders[i].terms=target.terms
                    if (draft.reward or 0)*e.before~=e.previousReward*draft.qty then
                        state.orders[i].terms=e.id
                    end
                end
            end
        elseif delta>0 and payment>=0 and signature(state.orders[1])==signature(draft) then
            local extra=copy(draft)
            state.partSerial=state.partSerial+1
            extra.id=e.root.."-P"..state.partSerial
            extra.qty=delta
            extra.reward=payment
            if payment>0 or e.previousReward>0 then extra.terms=e.id end
            table.insert(state.orders,1,extra)
        else return false end
        return true
    end
    local function applyMove(state,e,only)
        local total,moved=0
        for i=only or 1,only or #e.picks do
            local pick=e.picks[i]
            local selected
            for _,row in ipairs(state.orders) do
                if row.token==pick.token and row.stage==e.stage and offer(row)==e.key then
                    selected=row break
                end
            end
            if selected and net.can(selected,e.forward,e.actor,e.author) then
                local n=math.min(pick.qty,selected.qty)
                if e.kind=="CANCEL" then n=selected.qty end
                if selected.partial~=false or n==pick.qty then
                    local part=movePart(state,selected,e.forward,n,e.at,e.actor)
                    if part then
                        -- Never attach a losing crafter's follow-up to a winner's
                        -- part, even when replay changes the numeric part IDs.
                        if part.stage~=1 then part.token=e.id.."."..i end
                        if e.kind=="TAKE" or e.kind=="READY" or e.kind=="BACK" then
                            part.crafterGUID=e.author
                        elseif part.stage==1 then part.crafterGUID=nil end
                        total=total+n
                        moved=part
                    end
                end
            end
        end
        return total,moved
    end
    -- B6 final records share the journal inventory and repair path. A string
    -- in closed is the ID of a seal, a list still points at replayable events.
    local week,retention=7*86400,90*86400
    local due,nextSweep
    local function finalRecord(root,stamp,rows)
        local header="Z~"..root.."~"..stamp
        if now()-stamp>=retention then return header end
        local first,done,cancel,reward=nil,0,0,0
        local workers={}
        for _,o in ipairs(rows) do
            if o.item then first=first or o end
            reward=reward+(o.reward or 0)
            if o.stage==6 then cancel=cancel+o.qty
            else
                done=done+o.qty
                if o.crafter then
                    local key=enc(o.crafter)
                    workers[key]=(workers[key] or 0)+o.qty
                end
            end
        end
        if not first then return end
        local parts={}
        for name,n in pairs(workers) do parts[#parts+1]=name.."~"..n end
        table.sort(parts)
        local body=table.concat({header,first.posted,first.guild and 1 or 0,first.itemID or "",
            first.spellID or "",enc(first.item),enc(first.customer),done,cancel,reward},"~")
        if #parts>0 then body=body.."~"..table.concat(parts,"~") end
        if #body<=maxBody then return body end
    end
    local function validateFinal(body)
        local f=split(body)
        assert(f[1]=="Z" and rootOK(f[2]) and #body<=maxBody)
        local age=now()-number(f[3],1,9999999999)
        if #f==3 then assert(age>=retention)
        else
            assert(age>=week and #f>=12 and #f%2==0)
            number(f[4],1,tonumber(f[3])+300)
            assert(f[6]=="" or f[7]=="")
            number(f[5],0,1)
            for i=6,7 do if f[i]~="" then number(f[i],1,99999999) end end
            assert(dec(f[8],320)~="" and dec(f[9],64)~="")
            local done=number(f[10],0,9999999999)
            assert(done+number(f[11],0,9999999999)>0)
            number(f[12],0,99999999999999)
            for i=13,#f,2 do
                assert(dec(f[i],64)~="")
                done=done-number(f[i+1],1,done)
            end
        end
        return f[2],tonumber(f[3])
    end
    -- Retain contradictory records outside replication. A B6 seal has no
    -- causal frontier, so an ambiguous same-second edit cannot be discarded.
    function net.hold(body)
        data.held=data.held or {}
        local key=checksum(body)
        if data.held[key] then return false end
        if countKeys(data.held)>=64 then return net.refused("Review storage full") end
        data.held[key]=body
        return net.refused("Conflicting closure held for review")
    end
    function net.contradicts(e,stamp)
        return e.at>stamp or (e.at==stamp and e.kind=="EDIT")
    end
    local function seal(root,stamp,body,own,remote)
        local prior=closed[root]
        if not own then
            if conflicts[root] then return net.hold(body) end
            for _,e in ipairs(history[root] or {}) do
                if net.contradicts(e,stamp) then return net.hold(body) end
            end
            if type(prior)=="table" then
                for _,id in ipairs(prior) do
                    if net.contradicts(parse(data.journal[id]),stamp) then return net.hold(body) end
                end
            end
        end
        if now()-stamp>=retention then body="Z~"..root.."~"..stamp end
        if remote then
            -- A replacement may grow even when the number of records falls.
            local freed=0
            if type(prior)=="string" then freed=#data.journal[prior]
            elseif prior then
                for _,id in ipairs(prior) do freed=freed+#data.journal[id] end
            else
                for _,e in ipairs(history[root] or {}) do freed=freed+#e.body end
            end
            if (freed==0 and usage.events>=net.limits.events) or
               (#body>freed and bytes+#body-freed>net.limits.journal) then
                return net.refused("Journal budget reached")
            end
        end
        if type(prior)=="string" then
            local old=data.journal[prior]
            if old==body then return end
            -- Expiry is irreversible. Resolve divergent records deterministically.
            local oldStamp=tonumber(old:match("^Z~[^~]+~(%d+)"))
            local expired=not due[root]
            if not expired and now()-stamp<retention then
                -- Retain the losing full summary for review on either arrival order.
                if oldStamp>stamp or (oldStamp==stamp and old<body) then return net.hold(body) end
                net.hold(old)
            end
            if expired and now()-stamp<retention then return end
            if expired==(now()-stamp>=retention) and
                (oldStamp>stamp or (oldStamp==stamp and old<body)) then return end
        end
        local function drop(id)
            usage.events=usage.events-1
            bytes=bytes-#data.journal[id]
            data.journal[id]=nil
        end
        if type(prior)=="string" then drop(prior)
        elseif prior then for _,id in ipairs(prior) do drop(id) end
        else
            for _,e in ipairs(history[root] or {}) do drop(e.check) end
            archived=archived+1
        end
        if data.versions[root] then
            for i=#data.orders,1,-1 do
                if data.orders[i].root==root then table.remove(data.orders,i) end
            end
        end
        data.comments[root],data.verified[root],data.versions[root]=nil,nil,nil
        history[root],evidence[root],proof[root]=nil,nil,nil
        local id=checksum(body)
        data.journal[id],closed[root]=body,id
        due[root]=now()-stamp<retention and stamp+retention or nil
        bytes=bytes+#body
        usage.events=usage.events+1
        if usage.unbased[root] then
            usage.orphans=usage.orphans-usage.unbased[root]
            usage.unbased[root]=nil
        end
        usage.revision=(usage.revision or 0)+1
        keys,replica=nil,nil
        return true
    end
    local function seedRow(state,row)
        table.insert(state.orders,copy(row))
        state.partSerial=math.max(state.partSerial,tonumber(row.id:match("%-P(%d+)$")) or 0)
    end
    local function replay(root,focus,restoring,preview)
        local events=preview or history[root]
        table.sort(events,earlier)
        -- A rollback can produce two bodies for one legacy action. Keep
        -- both for recovery but apply only the earliest deterministic variant.
        local seen,unique={},{}
        for _,e in ipairs(events) do
            if not seen[e.id] then
                seen[e.id]=true
                unique[#unique+1]=e
            elseif not preview and not conflicts[root] then
                conflicts[root]=true
                net.conflicts=net.conflicts+1
                if not restoring then say("Conflicting order history. Check the balance before crafting.") end
            end
        end
        events=unique
        local base
        for _,e in ipairs(events) do
            if e.kind=="CREATE" then base=e break end
        end
        if not base then return end
        local state={orders={},partSerial=0}
        for _,row in ipairs(base.rows) do
            seedRow(state,row)
        end
        local comments,editID=base.comments,base.check
        local changed,applied
        for _,e in ipairs(events) do
            local n,moved
            if e.kind=="EDIT" and e.author==base.author then
                if edit(state,e) then comments=e.comments editID=e.check n=1 else n=0 end
            elseif e.stage then
                n,moved=applyMove(state,e)
            end
            if e==focus then
                changed=moved
                if e==events[#events] then applied=n or (e==base and 1 or 0) end
            end
            if not preview and n and e.author==guid then
                local old=results[e.check]
                if (old and old~=n) or (e==focus and n==0) then
                    say("Order #G"..root:match("(%d+)$").." reconciled. "..e.kind.." applied: "..n.." of "..(e.amount or 1)..". Check the board.")
                end
                results[e.check]=n
            end
        end
        if preview then return state.orders,comments,applied end
        local active=false
        for _,row in ipairs(state.orders) do
            if row.stage<=3 then active=true break end
        end
        local wasArchived=closed[root]
        if wasArchived and active then archived=archived-1 closed[root],due[root]=nil,nil end
        if not restoring then
            for j=#data.orders,1,-1 do
                if data.orders[j].root==root then table.remove(data.orders,j) end
            end
        end
        -- The complete event history remains authoritative. Only discard
        -- derived cards for fully closed roots, never a partially filled one.
        if not active then
            if not wasArchived then archived=archived+1 end
            data.comments[root],data.verified[root],evidence[root]=nil,nil,nil
            data.versions[root]=nil
            proof[root]=nil
            -- Retain only references to immutable journal entries in RAM.
            -- A genuinely new event can still require a complete replay.
            local ids={}
            for i,event in ipairs(history[root]) do ids[i]=event.check end
            closed[root],history[root]=ids,nil
            -- A relay can be missing a later EDIT. Only the customer's own
            -- board may originate a seal, never a partially received page.
            if base.author==guid and not conflicts[root] then
                local stamp=events[#events].at
                due[root]=stamp+week
                if restoring and now()>=due[root] then
                    local body=finalRecord(root,stamp,state.orders)
                    if body then seal(root,stamp,body,true) end
                end
            end
            return changed
        end
        for i=#state.orders,1,-1 do
            local row=state.orders[i]
            loc.onBoard(row)
            row.rev=#history[root]
            if restoring then data.orders[#data.orders+1]=row
            else table.insert(data.orders,1,row) end
        end
        local notes={}
        for i,c in ipairs(comments) do notes[i]=copy(c) end
        data.comments[root]=#notes>0 and notes or nil
        local bodies={}
        for i,event in ipairs(history[root]) do bodies[i]=event.check end
        -- A revision invalidates the exact checksum, but a partial claim
        -- does not erase direct observation of the order in this session.
        local seen=evidence[root]
        evidence[root]=nil
        if seen and seen.witnessed and not conflicts[root] then
            evidence[root]={witnessed=true}
        end
        data.versions[root]={owner=base.actor,ownerGUID=base.author,edit=editID,conflict=conflicts[root],rev=#history[root],active=active,
            check=#history[root].."."..checksum(table.concat(bodies,"\n"))}
        return changed,applied
    end
    -- Diagnostics only. Work in slices and abort if the ledger changes between
    -- frames. A replay uses detached rows and never publishes or seals anything.
    function net.inspect()
        local source,revision=data,usage.revision
        local actual={}
        local pos,cursor,phase=1,nil,"cards"
        local processed,archiveBytes,damaged,balances,checked=0,0,0,0,0
        local available,learned,saved,unmatched=0,0,0,0
        local recipes=db.learnedRecipes[guid] or {}
        local task,body,offset,ha,hb
        local clock=debugprofilestop
        local function finishRoot()
            if task.bad or (task.list and next(task.list)) then balances=balances+1 end
            if task.list then unmatched=unmatched-1 end
            actual[cursor]=nil
            task=nil
        end
        -- Live replay already sorts history. Reuse that ordering and the same
        -- row/EDIT/move primitives, but allow a pause even within a multi-pick.
        local function rootStep()
            local t=task
            local i=t.i
            local e=t.events[i]
            if t.phase=="find" then
                if e then
                    if source.journal[e.check]~=e.body then damaged=damaged+1 end
                    if i>1 and earlier(e,t.events[i-1]) then damaged=damaged+1 end
                    if not t.seen[e.id] then
                        t.seen[e.id]=i
                        if not t.base and e.kind=="CREATE" then t.base=e end
                    end
                elseif not t.base then
                    finishRoot()
                    return 1
                else
                    t.phase,t.i="seed",1
                    return 1
                end
            elseif t.phase=="seed" then
                local row=t.base.rows[i]
                if not row then t.phase,t.i="apply",1 return 1 end
                seedRow(t,row)
            elseif t.phase=="apply" then
                if not e then
                    checked=checked+1
                    if not t.list or not source.versions[cursor] then t.bad=true end
                    t.phase,t.i="check",1
                    return 1
                end
                if t.seen[e.id]==i then
                    if e.kind=="EDIT" and e.author==t.base.author then edit(t,e)
                    elseif e.stage then
                        local pick=t.pick or 1
                        applyMove(t,e,pick)
                        if pick<#e.picks then t.pick=pick+1 else t.pick=nil end
                    end
                end
                if not t.pick then t.i=i+1 end
                return 2+math.floor(#t.orders/32)
            else
                local o=t.orders[i]
                if not o then finishRoot() return 1 end
                local a=t.list and t.list[o.id]
                if not a or a.qty~=o.qty or a.stage~=o.stage or (a.reward or 0)~=(o.reward or 0)
                    or a.token~=o.token or a.crafterGUID~=o.crafterGUID or itemKey(a)~=itemKey(o) then t.bad=true end
                if a then t.list[o.id]=nil end
            end
            t.i=i+1
            return 1
        end
        return function()
            if data~=source or revision~=usage.revision then
                return "Integrity = interrupted (board changed). Reopen Diagnostics."
            end
            -- Use both a wall-clock target and finite work limits for clients
            -- without the profiler. Do not reset the game's shared timer.
            local deadline=clock and clock()+.9
            local budget=clock and 2048 or 128
            while budget>0 do
                budget=budget-1
                if phase=="cards" then
                    local o=source.orders[pos]
                    if o then
                        local list=actual[o.root]
                        if not list then list={} actual[o.root]=list unmatched=unmatched+1 end
                        if list[o.id] then balances=balances+1 end
                        list[o.id]=o
                        pos=pos+1
                    else phase="active" end
                elseif phase=="active" then
                    if task then budget=budget-rootStep()
                    else
                        local events
                        cursor,events=next(history,cursor)
                        if cursor then
                            task={events=events,phase="find",i=1,seen={},orders={},partSerial=0,list=actual[cursor]}
                        else phase="archive" end
                    end
                elseif phase=="archive" then
                    local id
                    if task then
                        id=task[pos]
                        pos=pos+1
                        if not id then task=nil end
                    else
                        cursor,id=next(closed,cursor)
                        if not cursor then phase="journal"
                        elseif type(id)=="table" then task,pos,id=id,1,nil end
                    end
                    if id then
                        local entry=source.journal[id]
                        if entry then archiveBytes=archiveBytes+#entry else damaged=damaged+1 end
                    end
                elseif phase=="journal" then
                    if not body then
                        cursor,body=next(source.journal,cursor)
                        if not cursor then phase="catalog"
                        else
                            processed=processed+1
                            if type(body)~="string" then damaged=damaged+1 body=nil end
                            offset,ha,hb=1,0,7
                        end
                    end
                    if body then
                        local last=math.min(#body,offset+1023)
                        ha,hb=checksumRange(body,offset,last,ha,hb)
                        budget=budget-math.ceil((last-offset+1)/32)
                        offset=last+1
                        if last==#body then
                            if string.format("%08x%08x",ha,hb)~=cursor then damaged=damaged+1 end
                            body=nil
                        end
                    end
                elseif phase=="catalog" then
                    local entry
                    cursor,entry=next(catalog,cursor)
                    if not cursor then phase="learned"
                    elseif entry.orderable or entry.spellID then available=available+1 end
                elseif phase=="learned" then
                    cursor=next(recipes,cursor)
                    if not cursor then phase="invalid" else learned=learned+1 end
                elseif phase=="invalid" then
                    cursor=next(source.invalid or {},cursor)
                    if not cursor then phase="recovery" else saved=saved+1 end
                elseif phase=="recovery" then
                    cursor=next(db.recovery or {},cursor)
                    if not cursor then phase="done" break end
                    saved=saved+1
                end
                if deadline and clock()>=deadline then return end
            end
            if phase~="done" then return end
            balances=balances+unmatched
            if processed~=usage.events then damaged=damaged+1 end
            local issues=balances+damaged+saved+usage.orphans+net.conflicts+countKeys(source.held)
            local age=usage.match and math.max(0,math.floor(GetTime()-usage.match)).."s ago" or "none this session"
            local sync=repair and repair.expires>=GetTime() and "repairing" or #waiting>0 and "queued" or "idle"
            return string.format("Integrity = %s   Active roots = %d   Balance mismatches = %d\nJournal errors = %d   Quarantined = %d   Archived bodies = %.1f KiB\nSync = %s   Last matching peer inventory = %s",
                issues==0 and "OK" or "REVIEW",checked,balances,damaged,saved,archiveBytes/1024,sync,age),
                "Catalog = "..available.."   Learned = "..learned
        end
    end
    -- Only History requests these snapshots. Never retain derived rows in the DB.
    function net.historySource(store)
        local roots,localRows={},{}
        if store==data then
            for root,ids in pairs(closed) do
                if type(ids)~="string" or due[root] then roots[#roots+1]=root end
            end
        else
            local active={}
            for _,o in ipairs(store.orders) do
                local root=o.root or o.id
                if o.stage<=3 then active[root]=true
                elseif o.stage==5 or o.stage==6 then
                    localRows[root]=localRows[root] or {}
                    table.insert(localRows[root],o)
                end
            end
            for root in pairs(localRows) do if not active[root] then roots[#roots+1]=root end end
        end
        return roots,function(root)
            local rows,comments=localRows[root],store.comments[root]
            if store==data then
                local ids=closed[root]
                if not ids then return end
                if type(ids)=="string" then
                    if not due[root] or now()>=due[root] then return end
                    local f=split(store.journal[ids])
                    local r={root=root,finished=tonumber(f[3]),posted=tonumber(f[4]),guild=f[5]=="1",
                        itemID=tonumber(f[6]),spellID=tonumber(f[7]),item=dec(f[8],320),customer=dec(f[9],64),
                        done=tonumber(f[10]),cancel=tonumber(f[11]),reward=tonumber(f[12]),workers={},compact=true,
                        mine=root:match("^([%w%-]+)%.")==guid}
                    for i=13,#f,2 do
                        local name=dec(f[i],64)
                        r.workers[name]=tonumber(f[i+1])
                        if name==me then r.work=true end
                    end
                    return r
                end
                local events={}
                for i,id in ipairs(ids) do
                    local e=parse(store.journal[id])
                    e.check=id
                    events[i]=e
                end
                rows,comments=replay(root,nil,true,events)
            end
            if not rows then return end
            local r={root=root,done=0,cancel=0,reward=0,finished=0,workers={},notes=comments}
            for _,o in ipairs(rows) do
                if o.item and not r.item then
                    r.item,r.itemID,r.spellID,r.icon=o.item,o.itemID,o.spellID,o.icon
                    r.customer,r.guild,r.posted,r.mine=o.customer,o.guild,o.posted,net.owns(o)
                end
                r.finished=math.max(r.finished,o.finished or o.cancelled or o.archived or o.posted or 0)
                r.reward=r.reward+(o.reward or 0)
                if o.stage==6 then r.cancel=r.cancel+o.qty
                elseif o.stage==5 then
                    r.done=r.done+o.qty
                    if o.crafter then
                        r.workers[o.crafter]=(r.workers[o.crafter] or 0)+o.qty
                        if net.assigned(o) then r.work=true end
                    end
                end
            end
            if r.item then return r end
        end
    end
    local function index(e,restoring)
        local prior=closed[e.root]
        if type(prior)=="string" then
            local stamp=tonumber(data.journal[prior]:match("^Z~[^~]+~(%d+)"))
            if net.contradicts(e,stamp) then return net.hold(e.body) end
            return false
        end
        e.check=checksum(e.body)
        if data.journal[e.check] then return false end
        local list=history[e.root] or prior
        local orphan=e.kind~="CREATE" and (not list or usage.unbased[e.root])
        if not restoring then
            if usage.events>=net.limits.events or bytes+#e.body>net.limits.journal or (list and #list>=net.limits.root) then
                return net.refused("Journal budget reached")
            end
            if orphan and usage.orphans>=net.limits.orphans then return net.refused("Waiting for missing creates") end
        end
        if orphan then
            usage.unbased[e.root]=(usage.unbased[e.root] or 0)+1
            usage.orphans=usage.orphans+1
        elseif usage.unbased[e.root] then
            usage.orphans=usage.orphans-usage.unbased[e.root]
            usage.unbased[e.root]=nil
        end
        usage.events=usage.events+1
        data.journal[e.check]=e.body
        bytes=bytes+#e.body
        if e.kind=="CREATE" then
            local prev=authors[e.actor]
            authors[e.actor]=(prev==nil or prev==e.author) and e.author or false
        end
        usage.revision=(usage.revision or 0)+1
        keys,replica=nil,nil
        list=history[e.root] or {}
        if closed[e.root] and not history[e.root] then
            for i,id in ipairs(closed[e.root]) do
                local prior=parse(data.journal[id])
                prior.check=id
                list[i]=prior
            end
        end
        history[e.root]=list
        list[#list+1]=e
        return true
    end
    local function append(e,localEvent,direct,defer)
        if not index(e) then return end
        local changed,applied=replay(e.root,(localEvent or direct) and e)
        if localEvent then
            local message=emit(e.body,"E"..e.id)
            if message and e.kind=="TAKE" then
                claims[e.id]=math.huge
                message.claim=e.id
            end
            advertise(e.root)
        else
            local meta=data.versions[e.root]
            if direct and meta and meta.edit==e.check and e.rows and e.author==meta.ownerGUID then
                proof[e.root]={sender=direct,edit=e.check}
            end
            -- Only a live CREATE from its author establishes initial trust.
            -- A repair (R) requires a separate matching customer report.
            if direct and e.kind=="CREATE" and meta and meta.active and meta.rev==1
                and e.author==meta.ownerGUID and e.at<=now()+5 and now()-e.at<ttl then
                evidence[e.root]={at=e.at,match=true,witnessed=true}
                data.verified[e.root]=e.at
            end
            if (meta and meta.ownerGUID==guid) or (closed[e.root] and e.author==guid) then advertise(e.root) end
            net.received=net.received+1
            if net.refresh then net.refresh(e.root,defer) end
            -- No alerts from repair pages, replay, duplicate or superseded events.
            if direct and applied and applied>0 and meta and not meta.conflict and e.author~=guid
                and e.at<=now()+5 and now()-e.at<ttl then
                alerts.live(e,meta,applied)
            end
        end
        return changed,true
    end
    local function record(root,kind,payload,quiet)
        if not quiet and (#queue>=150 or scope~=identity()) then
            return nil,false,T("Sync busy or guild changed. Try again shortly.")
        end
        local origin=data.origin
        local seq=sequence+1
        local stamp,clock=now(),0
        for _,prev in ipairs(history[root] or {}) do
            if prev.at>stamp then stamp,clock=prev.at,prev.clock+1
            elseif prev.at==stamp then clock=math.max(clock,prev.clock+1) end
        end
        local body=table.concat({"E",origin,seq,root,enc(me),stamp,clock,kind,payload},"~")
        if #body>maxBody then return nil,false,T("Order too large. Shorten the comment or publish separately.") end
        local ok,e=pcall(parse,body)
        if not ok then return nil,false end
        if quiet then
            if index(e,true) then sequence=seq return nil,true end
            return nil,false
        end
        if e.rows then
            if closed[root] or (kind=="CREATE" and history[root]) then return nil,false end
            if kind=="EDIT" then
                local trial={}
                for i,event in ipairs(history[root] or {}) do trial[i]=event end
                e.check=checksum(body)
                trial[#trial+1]=e
                local _,_,applied=replay(root,e,false,trial)
                if applied~=1 then return nil,false end
            end
        end
        local moved,committed=append(e,true)
        if committed then sequence=seq end
        return moved,committed
    end
    -- Compare the entire content set, including archived events. Only
    -- mismatching journals need paginated key exchange.
    local function inventory()
        if keys then return end
        keys={}
        for id in pairs(data.journal) do keys[#keys+1]=id end
        table.sort(keys)
        digest=checksum(table.concat(keys))
    end
    local function manifest(hello)
        inventory()
        local kind=hello and "H" or "M"
        emit(kind.."~"..#keys.."~"..digest,kind)
        advertise()
        if hello~=nil or not cooldown.directory or cooldown.directory<GetTime() then
            offerTrades()
            cooldown.directory=GetTime()+300
        end
    end
    function net.sync()
        if data then manifest(true) end
    end
    local function restore()
        evidence={}
        due,nextSweep={},GetTime()+3600
        usage={events=0,unbased={},orphans=0,profiles=0,recipes=0,owners={},walks={}}
        net.paintDue=nil
        for _,profile in pairs(book.directory()) do
            if profile.guid and profile.guid~=guid then
                usage.profiles=usage.profiles+1
                usage.recipes=usage.recipes+countKeys(profile.recipes)
                usage.owners[profile.guid]=(usage.owners[profile.guid] or 0)+1
            end
        end
        local finals={}
        roster,proof=nil,{}
        data.verified=data.verified or {}
        mismatch,authors,live,archived,bytes,replica,closed={},{},{},0,0,nil,{}
        history,results,claims,repair,sequence={},{},{},nil,0
        keys,conflicts,net.conflicts=nil,{},0
        session=tostring(now())..string.format("%06d%06d",math.random(0,999999),math.random(0,999999))
        waiting={}
        local tick=math.floor(GetTime()*1000)%100000
        session=session..string.format("%05d",tick)
        packetPrefix=tag(session)
        data.origin=guid.."-"..session
        if not data.journal then
            -- Only import the customer's own live B2 records. A stale cached
            -- copy must never resurrect an order cancelled before upgrade.
            data.journal={}
            data.legacy={orders=data.orders,comments=data.comments,versions=data.versions}
            for root,meta in pairs(data.versions) do
                if type(meta)=="table" and meta.owner==me and meta.active then
                    local ok,_,stored=pcall(function() return record(root,"CREATE",snapshot(root),true) end)
                    if not ok or not stored then net.quarantine("legacy migration",root) end
                end
            end
        else
            local old=data.journal
            local imported={}
            for _,body in pairs(old) do
                local final=type(body)=="string" and body:sub(1,2)=="Z~"
                local ok,e,stamp=pcall(final and validateFinal or parse,body)
                if ok and final then finals[#finals+1]={e,stamp,body}
                elseif ok then imported[#imported+1]=e
                else
                    data.invalid=data.invalid or {}
                    data.invalid[#data.invalid+1]=body
                    if #data.invalid==1 then say("Unreadable event saved separately. Check guild sync.") end
                end
            end
            data.journal={}
            data.orders,data.comments,data.versions={},{},{}
            for _,e in ipairs(imported) do index(e,true) end
        end
        data.orders,data.comments,data.versions={},{},{}
        for root in pairs(history) do replay(root,nil,true) end
        for _,f in ipairs(finals) do seal(f[1],f[2],f[3]) end
        table.sort(data.orders,function(a,b)
            if a.root==b.root then return a.id<b.id end
            local x,y=history[a.root],history[b.root]
            return earlier(y[#y],x[#x])
        end)
    end
    function net.newRoot(serialNumber)
        return guid.."."..session.."."..serialNumber
    end
    function net.pending(o)
        if not data or o.sample or o.stage~=2 then return false end
        for _,part in ipairs(o.parts or {o}) do
            local id=part.token and part.token:match("^(.+)%.%d+$")
            if claims[id] and GetTime()<claims[id] then return true end
        end
        return false
    end
    function net.publish(store,o,before,previousReward,notes)
        if store~=data or not o or o.sample or not net.owns(o) then return false end
        local ok,payload=pcall(snapshot,o.root,o,before,previousReward,notes)
        if not ok then return false end
        local _,committed,reason=record(o.root,before and "EDIT" or "CREATE",payload)
        return committed,reason or T("Order rejected. Check the draft and journal.")
    end
    function net.canPostBatch(store,n)
        -- Reserve space for an event and a verification message per item.
        if not data then return not identity() end
        return store==data and scope==identity() and #queue+2*n<=150
    end
    function net.move(store,o,forward,n)
        if store~=data then return moveQuantity(store,o,forward,n) end
        if forward and o.stage==1 and #queue>=150 then say("Guild queue full. Try again shortly.") return end
        if forward and net.pending(o) then say("Claim pending. Wait for Provisional before marking Ready.") return end
        if not net.valid(o) or not net.can(o,forward) or not n or n<1 or n>o.qty
            or n%1~=0 or (o.partial==false and n~=o.qty) then return end
        local kinds=forward and {"TAKE","READY","COMPLETE"} or {"CANCEL","RELEASE","BACK"}
        local picks={n,enc(offer(o))}
        for _,part in ipairs(o.parts or {o}) do
            local take=math.min(n,part.qty)
            picks[#picks+1]=part.token
            picks[#picks+1]=take
            n=n-take
            if n==0 then break end
        end
        return record(o.root,kinds[o.stage],table.concat(picks,"~"))
    end
    local function requestPage(peer,start)
        if emit("G~"..peer.."~"..start,"G") then
            repair={peer=peer,start=start,expires=GetTime()+30,deadline=GetTime()+120}
        end
    end
    -- Hold different inventories heard during a repair, so one login
    -- can recover changes from multiple otherwise disconnected replicas.
    local function nextRepair()
        if repair and repair.expires>=GetTime() then return end
        repair=nil
        while #waiting>0 do
            local offer=table.remove(waiting,1)
            inventory()
            if offer.digest~=digest then
                requestPage(offer.peer,1)
                return
            end
        end
    end
    local function dispatch(sender,peer,body,channelName)
        local bound=net.binding(channelName,peer)
        assert(bound~=false)
        local f=split(body)
        local kind=f[1]
        if kind=="J" or kind=="F" or kind=="P" then
            tradePacket(peer,f)
        elseif kind=="V" and #f>=4 and #f%2==0 then
            if bound then observe(peer,f,channelName) end
        elseif kind=="E" or kind=="R" or kind=="Z" then
            local e,root,stamp
            if kind=="Z" then root,stamp=validateFinal(body)
            else e=parse("E"..body:sub(2)) end
            if kind=="E" then
                assert(e.actor==sender and e.author==peer)
            else
                local id=checksum(e and e.body or body)
                if not repair or repair.peer~=peer or not repair.missing or
                    not repair.missing[id] or repair.expires<GetTime() then return end
                repair.missing[id]=nil
                repair.stream=nil
                repair.expires,repair.deadline=GetTime()+30,GetTime()+120
            end
            if e then append(e,false,kind=="E" and bound and channelName,kind=="R")
            else
                local visible=data.versions[root]
                if seal(root,stamp,body,false,true) and visible and net.refresh then net.refresh(root,true) end
            end
            if kind~="E" and not next(repair.missing) then
                local after=repair.after
                repair=nil
                if after then requestPage(peer,after) end
            end
        elseif (kind=="M" or kind=="H") and #f==3 then
            inventory()
            local count=number(f[2],0,99999999)
            if count==#keys and digest==f[3] then
                replica={peer=peer,expires=GetTime()+ttl}
                if bound then usage.match=GetTime() end
            elseif replica and replica.peer==peer then replica=nil end
            if count>0 and digest~=f[3] and #waiting<100 then
                local known=repair and repair.peer==peer and repair.expires>=GetTime()
                for _,offer in ipairs(waiting) do
                    if offer.digest==f[3] or offer.peer==peer then known=true break end
                end
                if not known then waiting[#waiting+1]={peer=peer,digest=f[3]} end
                nextRepair()
            end
            if kind=="H" and (not cooldown.hello or cooldown.hello<GetTime()) then
                cooldown.hello=GetTime()+2
                manifest(false)
            end
        elseif kind=="G" and #f==3 and f[2]==guid then
            inventory()
            local start=number(f[3],1,99999999)
            -- keys is immutable after inventory(). Pin the advertised order
            -- for this walk rather than re-slicing a changing sorted table.
            local walk=usage.walks[peer]
            if start==1 or not walk or walk.expires<GetTime() then
                if not walk and countKeys(usage.walks)>=8 then return net.refused("Inventory walks busy") end
                walk={keys=keys}
                usage.walks[peer]=walk
            end
            walk.expires=GetTime()+180
            local last=math.min(#walk.keys,start+23)
            if last<start then return end
            local page={"K",start,last<#walk.keys and 1 or 0}
            for i=start,last do page[#page+1]=walk.keys[i] end
            emit(table.concat(page,"~"),"K"..peer..":"..start)
            if last==#walk.keys then usage.walks[peer]=nil end
        elseif kind=="K" and #f>=4 and #f<=27 and repair and not repair.missing
            and repair.peer==peer and repair.expires>=GetTime() and tonumber(f[2])==repair.start then
            local want={"D",peer}
            local missing={}
            for i=4,#f do
                local id=f[i]
                assert(#id==16 and id:match("^%x+$"))
                if not data.journal[id] then
                    want[#want+1]=id
                    missing[id]=true
                end
            end
            local after=f[3]=="1" and repair.start+#f-3 or nil
            if #want>2 and emit(table.concat(want,"~"),"D") then
                repair.missing,repair.after,repair.expires=missing,after,GetTime()+30
                repair.deadline=GetTime()+120
            else
                repair=nil
                if after then requestPage(peer,after) end
            end
        elseif kind=="D" and f[2]==guid and #f<=26 then
            local roots={}
            for i=3,#f do
                local entry=data.journal[f[i]]
                if entry and entry:sub(1,2)=="Z~" then
                    emit(entry,"Z"..f[i])
                elseif entry then
                    emit("R"..entry:sub(2),"R"..f[i])
                    roots[entry:match("^E~[^~]+~%d+~([^~]+)")]=true
                end
            end
            advertise(nil,roots)
        else return false end
        return true
    end
    function net.activate()
        local id=identity()
        if id==scope then return end
        if board then
            board:Hide()
            board=nil
        end
        alerts.clear()
        alerts.reset()
        scope,data,net.data,net.refresh=id,nil,nil,nil
        book.waitingSpells={}
        queue,packets,cooldown={},{},{}
        budget,cleanupAt={},0
        net.clearStats()
        if not scope then nextCheck=GetTime()+3 return end
        guid,me=UnitGUID("player"),UnitName("player")
        db.guildBoards=db.guildBoards or {}
        local key=scope.."/"..guid
        -- Preserve a 0.3.0b board if the old realm key is still available.
        if not db.guildBoards[key] then
            local name,_,_,realm=GetGuildInfo("player")
            realm=(realm~="" and realm) or (GetNormalizedRealmName and GetNormalizedRealmName()) or (GetRealmName and GetRealmName())
            if name and type(realm)=="string" and realm~="" then
                local old=realm:gsub("%s","").."/"..name.."/"..guid
                if old~=key and db.guildBoards[old] then
                    db.guildBoards[key],db.guildBoards[old]=db.guildBoards[old],nil
                end
            end
        end
        data=net.ensure(db.guildBoards,key)
        net.normalizeBoard(data,key)
        net.data=data
        net.tag=tag(scope)
        nextCheck=GetTime()+60+math.random(0,10)
        nextSend=GetTime()+1
        restore()
        book.visibility(false)
        book.restoreEnchants()
        net.sync()
    end
    -- Charge the sender supplied by the guild channel, independent of the
    -- character ID inside a packet. Allow short bursts after a client stall.
    local function allowance(sender,t)
        local b=budget[sender]
        if not b then
            b={credit=48,at=t,pending=0}
            budget[sender]=b
        end
        b.credit=math.min(48,b.credit+math.max(0,t-b.at)*12)
        b.at=t
        if b.credit<1 then limited=limited+1 return end
        b.credit=b.credit-1
        return b
    end
    local function discard(key,p)
        packets[key]=nil
        p.owner.pending=p.owner.pending-1
    end
    local function process(name,peer,body,channelName)
        local ok,accepted=pcall(dispatch,name,peer,body,channelName)
        if not ok then
            invalid=invalid+1
            last="Board: invalid packet"
        elseif accepted then live[peer]=GetTime()+ttl end
    end
    function net.receive(msg,sender)
        if not data or type(sender)~="string" or scope~=identity() then return end
        local name=sender:match("^([^%s%-|%c]+)")
        if not name or #name>64 or #sender>160 or #msg>250 then invalid=invalid+1 return end
        local group,peer,id,i,n,chunk=msg:match("^B6:(%d+):([%w%-]+):(%d+):(%d+):(%d+):(.+)$")
        if not group then invalid=invalid+1 return end
        if group~=net.tag or peer==guid then return end
        local t=GetTime()
        if not sender:match("^[^%s|%c%-]+$") and not sender:match("^[^%s|%c%-]+%-[^%s|%c]+$") then
            invalid=invalid+1 return
        end
        if net.binding(sender,peer)==false then invalid=invalid+1 return end
        local b=allowance(sender,t)
        if not b then return end
        i,n=tonumber(i),tonumber(n)
        if #peer>32 or #id>20 or i<1 or i>n or n>math.ceil(maxBody/fragmentSize)
            or #chunk>fragmentSize or (i<n and #chunk~=fragmentSize)
            or (i-1)*fragmentSize+#chunk>maxBody then invalid=invalid+1 return end
        -- One-fragment orders do not need a reassembly slot.
        if n==1 then return process(name,peer,chunk,sender) end
        local key=sender..":"..peer..":"..id
        local p=packets[key]
        if p and t>=p.expires then
            discard(key,p)
            expired=expired+1
            p=nil
        end
        if not p then
            if b.pending>=8 or countKeys(packets)>=64 then limited=limited+1 return end
            p={parts={},n=n,count=0,expires=t+90,owner=b}
            packets[key]=p
            b.pending=b.pending+1
        end
        if p.n~=n then invalid=invalid+1 return end
        if p.parts[i] then return end
        p.parts[i]=chunk
        p.count=p.count+1
        -- B6 reveals the requested checksum only after reassembly. Extend
        -- one candidate stream for this peer, only for new fragments.
        if repair and repair.peer==peer and repair.missing and t<=repair.expires then
            if not repair.stream and p.parts[1] and p.parts[1]:match("^[RZ]~") then
                repair.stream=key
            end
            if repair.stream==key then
                repair.expires=math.min(repair.deadline,t+30)
                p.expires=math.min(repair.deadline,t+90)
            end
        end
        if p.count==p.n then
            discard(key,p)
            process(name,peer,table.concat(p.parts),sender)
        end
    end
    local elapsed,nextIdentity=0,0
    frame:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed<.1 then return end
        elapsed=0
        if not db then return end
        local t=GetTime()
        alerts.step(t)
        loc.step(t)
        if net.paintDue and t>=net.paintDue then
            net.paintDue=nil
            if net.refresh then net.refresh() end
        end
        if not data then
            if t>=nextCheck then nextCheck=t+3 net.activate() end
            return
        end
        -- Guild events switch scopes immediately. Skip only idle polling;
        -- outbound work still checks the current guild before dispatch.
        if t>=nextIdentity or queue[1] or #waiting>0 or t>=nextCheck or t>=nextSweep then
            if scope~=identity() then net.activate() return end
            nextIdentity=t+1
        elseif t<cleanupAt and not next(claims) and not next(packets) then
            return
        end
        if t>=nextSweep then
            nextSweep=t+3600
            for root,expires in pairs(due) do
                if now()>=expires then
                    local ids=closed[root]
                    if type(ids)=="string" then
                        local stamp=expires-retention
                        seal(root,stamp,"Z~"..root.."~"..stamp)
                    elseif ids then
                        history[root]={}
                        for i,id in ipairs(ids) do
                            local e=parse(data.journal[id])
                            e.check=id
                            history[root][i]=e
                        end
                        replay(root,nil,true)
                    end
                end
            end
        end
        if t>=nextCheck then
            nextCheck=t+60+math.random(0,10)
            manifest()
        end
        if #waiting>0 then nextRepair() end
        for id,c in pairs(claims) do if t>=c then claims[id]=nil end end
        for key,p in pairs(packets) do
            if t>=p.expires then discard(key,p) expired=expired+1 end
        end
        if t>=cleanupAt then
            cleanupAt=t+15
            for id,walk in pairs(usage.walks) do if t>=walk.expires then usage.walks[id]=nil end end
            for sender,b in pairs(budget) do
                if b.pending==0 and t-b.at>=15 then budget[sender]=nil end
            end
            for key,untilTime in pairs(cooldown) do if t>=untilTime then cooldown[key]=nil end end
            for id,untilTime in pairs(live) do if t>=untilTime then live[id]=nil end end
            for name,v in pairs(mismatch) do if t>=v.expires then mismatch[name]=nil end end
        end
        local q=queue[1]
        if not q or t<nextSend then return end
        local header=table.concat({"B6",net.tag,guid,q.id,q.pos,q.n,""},":")
        local chunk=q.body:sub(1+(q.pos-1)*fragmentSize,q.pos*fragmentSize)
        if send(header..chunk) then
            net.sent=net.sent+1
            nextSend=t+.18
            q.pos=q.pos+1
            if q.pos>q.n then
                if q.claim then claims[q.claim]=t+2 end
                table.remove(queue,1)
            end
        else nextSend=t+2 end
    end)
end

local function displayID(id)
    local serial=id:match("^[%w%-]+%.%d+%.(%d+.*)$")
    return serial and ("G"..serial) or id
end

local function merchantFrame(mask,width,height,plaque)
    local f=CreateFrame("Frame",nil,mask,BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(width,height)
    f:SetPoint("CENTER")
    fill(f,.087,.062,.041,1,6)
    parchment(f,10,.18)
    if f.SetBackdrop then
        f:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",edgeSize=26,
            tile=true,tileSize=32,insets={left=6,right=6,top=6,bottom=6}})
        f:SetBackdropBorderColor(1,.82,.53,1)
    end
    if plaque then
        local header=f:CreateTexture(nil,"ARTWORK")
        header:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
        header:SetPoint("TOP",0,14)
        header:SetSize(304,64)
    else
        strip(f,14,12,width-28,27,.19,.126,.067,"ARTWORK")
        strip(f,14,39,width-28,1,.56,.39,.15,"ARTWORK")
    end
    f.divider=strip(f,14,height-54,width-28,1,.49,.34,.14,"ARTWORK")
    return f
end

local function quantitySlider(f,x,y,width)
    local slider=CreateFrame("Slider",nil,f,BackdropTemplateMixin and "BackdropTemplate" or nil)
    slider:SetSize(width,17)
    slider:SetPoint("TOPLEFT",x,-y)
    slider:SetOrientation("HORIZONTAL")
    slider:SetValueStep(1)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    if slider.SetBackdrop then
        slider:SetBackdrop({
            bgFile="Interface\\Buttons\\UI-SliderBar-Background",
            edgeFile="Interface\\Buttons\\UI-SliderBar-Border",
            tile=true,tileSize=8,edgeSize=8,insets={left=3,right=3,top=6,bottom=6}})
    else
        local track=slider:CreateTexture(nil,"BACKGROUND")
        track:SetTexture("Interface\\Buttons\\UI-SliderBar-Background")
        track:SetSize(width,5)
        track:SetPoint("CENTER")
    end
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:GetThumbTexture():SetSize(26,26)
    return slider
end

local function quantityDialog(w,data,examples,refresh)
    local demo={orders=examples}
    local mask=CreateFrame("Frame",nil,w)
    mask:SetAllPoints(w)
    mask:SetFrameLevel(w:GetFrameLevel()+30)
    mask:EnableMouse(true)
    mask:EnableMouseWheel(true)
    fill(mask,0,0,0,.64,7)
    local f=merchantFrame(mask,366,254)
    local supply=book.supplyPanel(mask,f)
    mask.supply=supply
    supply:Hide()
    local heading=textAt(f,"GameFontNormalLarge",10,15,346,"CENTER")
    local icon=inventorySlot(f,24,50,36)
    local item=textAt(f,"GameFontNormal",74,50,270)
    local details=textAt(f,"GameFontHighlight",74,70,270)
    local message=textAt(f,"GameFontHighlightSmall",10,181,346,"CENTER")
    local input=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
    input:SetSize(78,24)
    input:SetPoint("TOPLEFT",113,-106)
    input:SetAutoFocus(false)
    input:SetMaxLetters(8)
    input:SetJustifyH("CENTER")
    local slider=quantitySlider(f,48,146,270)
    local order,forward,stage,limit,busy
    local function read()
        local s=input:GetText()
        if not s:match("^%d+$") then return end
        local n=tonumber(s)
        if n and n>=1 and n<=limit then return n end
    end
    local function sync(n,typing)
        if busy or not order then return end
        if not n then
            message:SetText(T("Enter a whole quantity from 1 to").." "..limit..".")
            return
        end
        busy=true
        n=math.max(1,math.min(limit,math.floor(n+.5)))
        if not typing then input:SetText(tostring(n)) end
        slider:SetValue(n)
        supply:update({itemID=order.itemID,spellID=order.spellID},n)
        local value=(order.reward or 0)>0 and ("   •   "..money(rewardShare(order,n))) or ""
        message:SetText(T("Remaining in").." "..B.columns[stage]..": "..(limit-n)..value)
        busy=false
    end
    input:SetScript("OnTextChanged",function(_,user) if user then sync(read(),true) end end)
    slider:SetScript("OnValueChanged",function(_,n) sync(n) end)
    button(f,66,106,34,"-",function() sync((read() or 1)-1) end)
    button(f,199,106,34,"+",function() sync((read() or 0)+1) end)
    button(f,239,106,61,T("Max"),function() sync(limit) end)
    local caution=merchantFrame(mask,366,210)
    textAt(caution,"GameFontNormalLarge",10,15,346,"CENTER"):SetText(T("Order may be outdated"))
    local summary=textAt(caution,"GameFontNormal",16,55,334,"CENTER")
    local checked=textAt(caution,"GameFontHighlightSmall",16,80,334,"CENTER")
    textAt(caution,"GameFontHighlight",12,106,342,"CENTER"):SetText(T("This order could already be filled or cancelled."))
    textAt(caution,"GameFontHighlightSmall",12,127,342,"CENTER"):SetText(T("Check the remaining quantity before crafting."))
    local pending
    local function commit(o,first,n,confirmed)
        local trust=net.trust(o)
        if not confirmed and first and o.stage==1 and
            (trust=="Unverified" or trust=="Conflict" or trust=="Version mismatch") then
            pending={order=o,n=n}
            mask.root=o.root
            summary:SetText(o.customer.."   •   "..n.." × "..loc.display(o))
            if trust=="Version mismatch" then
                checked:SetText("Customer v"..net.mismatch(o).." uses an incompatible board.")
            else
                checked:SetText(trust=="Conflict" and T("Conflicting history. Check with the customer.") or net.lastCheck(o))
            end
            input:ClearFocus()
            f:Hide()
            supply:Hide()
            caution:Show()
            mask:Show()
            return
        end
        local moved=net.move(o.sample and demo or data,o,first,n)
        mask:Hide()
        if not moved then say(T("Order changed. Select the card again.")) end
        refresh(moved)
    end
    button(caution,44,167,132,T("Take Anyway"),function()
        if pending then commit(pending.order,true,pending.n,true) end
    end)
    button(caution,190,167,132,T("Cancel"),function() mask:Hide() end)
    caution:Hide()
    local function accept()
        if not order or pending then return end
        local n=read()
        if not n then sync(nil) return end
        if order.stage==stage and order.qty==limit then
            return commit(order,forward,n)
        end
        mask:Hide()
        say(T("Order changed. Select the card again."))
        refresh()
    end
    local function cancel() mask:Hide() end
    button(f,44,211,132,T("Accept"),accept)
    button(f,190,211,132,T("Cancel"),cancel)
    input:SetScript("OnEnterPressed",accept)
    input:SetScript("OnEscapePressed",cancel)
    mask:SetScript("OnHide",function()
        order,pending=nil,nil
        supply:Hide()
        input:ClearFocus()
        caution:Hide()
        f:Show()
    end)
    mask:Hide()
    local function request(o,first,selected)
        if first and net.pending(o) then say(T("Claim pending. Wait for Provisional before marking Ready.")) return end
        if not net.valid(o) or not net.can(o,first) then say(T("Order changed or action not allowed.")) return end
        if selected or o.qty==1 or o.partial==false or (o.stage==1 and not first) then
            commit(o,first,selected or o.qty)
            return
        end
        order,forward,stage,limit=o,first,o.stage,o.qty
        supply:reset(o,false,first and stage==1)
        mask.root=o.root
        heading:SetText(first and B.action(o) or B.secondary[stage])
        item:SetText(loc.display(o))
        icon:SetTexture(orderIcon(o))
        details:SetText(o.customer.."   |   "..T("Available:").." "..limit)
        mask:Show()
        slider:SetMinMaxValues(1,limit)
        sync(limit)
        input:SetFocus()
        input:HighlightText()
    end
    return request,mask
end

local function mergeTarget(orders,draft)
    local key,best=itemKey(draft)
    for _,o in ipairs(orders) do
        if o.stage==1 and not o.sample and (o.customerGUID and net.owns(o) or not o.customerGUID and o.customer==draft.customer)
            and o.supply==draft.supply and sameRate(o,draft) and (o.reward or 0)+(draft.reward or 0)<=maxReward
            and (not o.guild)==(not draft.guild) and o.guildName==draft.guildName
            and (itemKey(o)==key or (not draft.spellID and not o.itemID and not o.spellID and o.item:lower()==draft.item:lower()))
            and (o.partial~=false)==draft.partial and o.qty+draft.qty<=9999
            and (not best or o.posted<best.posted or (o.posted==best.posted and o.root<best.root)) then
            best=o
        end
    end
    return best
end

-- A staged row and its notes remain detached until the journal accepts them.
function book.stage(data,root)
    if data~=net.data then return {comments={[root]=data.comments[root] or {}}} end
    local notes={}
    for i,c in ipairs(data.comments[root] or {}) do
        notes[i]={at=c.at,qty=c.qty,text=c.text}
    end
    return {comments={[root]=notes}}
end
function book.place(data,draft,merge)
    local failure=T("Order rejected. Check the draft and journal.")
    if type(draft.qty)~="number" or draft.qty%1~=0 or draft.qty<1 or draft.qty>9999
       or type(draft.reward)~="number" or draft.reward%1~=0 or draft.reward<0 or draft.reward>maxReward
       or type(draft.item)~="string" or draft.item=="" or not plainComment(draft.note or "") then
        return nil,false,failure
    end
    local target=merge and mergeTarget(data.orders,draft)
    local stamp=now()
    local serial=data.serial+1
    local root=target and target.root or (data==net.data and net.newRoot(serial) or string.format("L%04d",serial))
    local stage=book.stage(data,root)
    local row={}
    for k,v in pairs(target or draft) do row[k]=v end
    row.merge,row.note=nil,nil
    addComment(stage,root,draft.note,draft.qty,stamp)
    if target then
        row.reward=(target.reward or 0)+draft.reward
        row.qty=target.qty+draft.qty
    else
        row.id,row.root,row.posted,row.stage=root,root,stamp,1
    end
    if data==net.data then
        local ok,reason=net.publish(data,row,target and target.qty,target and target.reward,stage.comments[root])
        if not ok then return nil,false,reason or failure end
        for _,o in ipairs(data.orders) do
            if o.root==root and o.stage==1 then row=o break end
        end
    else
        if #stage.comments[root]>0 then data.comments[root]=stage.comments[root] end
        if target then
            target.reward,target.qty=row.reward,row.qty
            target.additions=target.additions or {}
            table.insert(target.additions,{at=stamp,qty=draft.qty})
            row=target
        else table.insert(data.orders,1,row) end
    end
    if not target then data.serial=serial end
    return row,target~=nil
end

-- Only the order slider rounds quantities. Text and +/- retain exact values.
local batchMax,travel=200,1000
local curve=math.log(1+(batchMax-1)/10)
local function batchQuantity(position)
    local n=1+10*(math.exp(curve*position/travel)-1)
    local step=n<=20 and 1 or n<=50 and 5 or n<=100 and 10 or 20
    return math.min(batchMax,math.floor(n/step+.5)*step)
end
local function batchPosition(n)
    return math.floor(travel*math.log(1+(math.min(n,batchMax)-1)/10)/curve+.5)
end

local function letterField(f,mask)
    local sheet=CreateFrame("Frame",nil,f)
    sheet:SetPoint("TOPLEFT",22,-198)
    sheet:SetSize(446,62)
    fill(sheet,.35,.22,.09,1)
    fill(sheet,.83,.69,.46,1,2,"BORDER")
    local paper=sheet:CreateTexture(nil,"BORDER")
    paper:SetDrawLayer("BORDER",1)
    paper:SetPoint("TOPLEFT",2,-2)
    paper:SetPoint("BOTTOMRIGHT",-2,2)
    paper:SetTexture("Interface\\QuestFrame\\QuestBG")
    paper:SetTexCoord(.05,.54,.16,.30)
    paper:SetVertexColor(1,.95,.83,.55)

    local scroll=CreateFrame("ScrollFrame",nil,sheet)
    scroll:SetPoint("TOPLEFT",12,-8)
    scroll:SetSize(422,46)
    scroll:EnableMouse(true)
    scroll:EnableMouseWheel(true)
    local note=CreateFrame("EditBox",nil,scroll)
    note:SetMultiLine(true)
    note:SetAutoFocus(false)
    note:SetMaxLetters(120)
    note:SetSize(422,46)
    note:SetFontObject(GameFontHighlight)
    note:SetShadowOffset(0,0)
    note:SetTextColor(.19,.10,.045)
    note:SetJustifyH("LEFT")
    if note.SetJustifyV then note:SetJustifyV("TOP") end
    scroll:SetScrollChild(note)
    local writable
    local function move(y)
        scroll:SetVerticalScroll(math.max(0,math.min(y,scroll:GetVerticalScrollRange())))
    end
    scroll:SetScript("OnMouseWheel",function(self,delta)
        move(self:GetVerticalScroll()-delta*15)
    end)
    scroll:SetScript("OnMouseDown",function() if writable then note:SetFocus() end end)
    note:SetScript("OnCursorChanged",function(self,_,y,_,height)
        if not writable or not self:HasFocus() then return end
        local top=scroll:GetVerticalScroll()
        if -y<top then move(-y)
        elseif height-y>top+46 then move(height-y-46) end
    end)
    note:SetScript("OnEscapePressed",function() mask:Hide() end)
    local function display(text,edit)
        writable=edit
        note:ClearFocus()
        note:EnableMouse(edit)
        note:SetText(text)
        note:SetCursorPosition(0)
        scroll:SetVerticalScroll(0)
    end
    return note,display
end

-- Freeze the per-craft bill with the order. A later scan must not change it.
function book.unpackSupply(s)
    if type(s)~="string" or #s>480 then return end
    local mode,id,low,high,list=s:match("^Materials (%a+) #(%d+) x(%d+)%-(%d+) (.+)$")
    if mode~="Customer" and mode~="Crafter" and mode~="Mixed" then return end
    id,low,high=tonumber(id),tonumber(low),tonumber(high)
    if id<1 or id>199999999 or low<1 or high<low or high>9999 then return end
    local plan={mode=mode,id=id,low=low,high=high,rows={}}
    local last=0
    for token in list:gmatch("%S+") do
        local item,n,total=token:match("^(%d+)=(%d+)/(%d+)$")
        item,n,total=tonumber(item),tonumber(n),tonumber(total)
        if not item or item<=last or item>99999999 or total<1 or total>9999 or n>total
            or (mode=="Customer" and n~=total) or (mode=="Crafter" and n~=0) then return end
        last=item
        plan.rows[#plan.rows+1]={item=item,total=total,mine=n}
    end
    if last>0 then return plan end
end

function book.recipePlan(item,spell,preferred)
    if not item and not spell then return end
    local directory=book.directory()
    local index=book.planIndex
    if not index or index.directory~=directory or index.version~=book.change then
        -- Store only the latest source per recipe, never a mutable supply plan.
        -- Most outputs have one recipe. Allocate a per-output map only for
        -- alternative recipes, keeping the lowest ID as the default.
        index={directory=directory,version=book.change,ids={},sources={},alternatives={}}
        for _,t in pairs(directory) do
            for id,r in pairs(t.recipes) do
                local k=r.output==0 and -id or r.output
                local first=index.ids[k]
                if not first or first==id then
                    if not first or index.sources[k].at<t.at then
                        index.ids[k],index.sources[k]=id,t
                    end
                else
                    local other=index.alternatives[k]
                    if not other then other={} index.alternatives[k]=other end
                    if id<first then
                        other[first]=index.sources[k]
                        index.ids[k],index.sources[k]=id,t
                    elseif not other[id] or other[id].at<t.at then
                        other[id]=t
                    end
                end
            end
        end
        book.planIndex=index
    end
    local key=item or -spell
    local id=index.ids[key]
    if not id then return end
    local source=index.sources[key]
    local other=index.alternatives[key]
    if preferred and other and other[preferred] then id,source=preferred,other[preferred] end
    local r=source.recipes[id]
    local best={mode="Negotiable",id=id,low=r.low,high=math.max(r.low,r.high),partial=r.partial,rows={}}
    if spell then best.low,best.high=1,1 end
    for mat,count in pairs(r.materials) do
        best.rows[#best.rows+1]={item=mat,total=count,mine=0}
    end
    table.sort(best.rows,function(a,b) return a.item<b.item end)
    return best
end

function book.supplyPanel(mask,f,changed)
    -- Take Order has less vertical space than the full order card.
    local height=f:GetHeight()
    local compact=height<374
    local firstY,step,rowHeight=compact and 64 or 74,compact and 45 or 49,compact and 42 or 44
    local panel=merchantFrame(mask,320,height)
    panel:ClearAllPoints()
    panel:SetPoint("LEFT",f,"RIGHT",2,0)
    panel:EnableMouseWheel(true)
    local title=textAt(panel,"GameFontNormal",14,20,292,"CENTER")
    local summary=textAt(panel,"GameFontHighlightSmall",15,compact and 46 or 52,290,"CENTER")
    local footer=textAt(panel,"GameFontHighlightSmall",14,height-44,292,"CENTER")
    local hint=textAt(panel,"GameFontNormalSmall",14,height-26,292,"CENTER")
    local plan,key,preferred,editable,offset,qty,revisionAt
    local slots={}
    local controls,viewing
    local function matName(row)
        local e=catalog["i"..row.item]
        return e and loc.display(e) or (plan.sample and B.demoMats[row.item]) or "Item #"..row.item
    end
    local function share(row)
        if plan.mode=="Customer" then return row.total end
        if plan.mode=="Crafter" then return 0 end
        if plan.mode=="Mixed" then return row.mine end
    end
    function panel:pack()
        if not plan or plan.mode=="Negotiable" then return end
        local out={"Materials "..plan.mode.." #"..plan.id.." x"..plan.low.."-"..plan.high}
        for _,row in ipairs(plan.rows) do
            out[#out+1]=row.item.."="..share(row).."/"..row.total
        end
        return table.concat(out," ")
    end
    local function paint()
        local complete=plan and plan.low>0 and not plan.partial and #plan.rows>0
        if editable then
            controls.mode:SetText(T("Materials:").." "..T(plan and plan.mode or "Negotiable"))
            controls.mode:SetEnabled(not not complete)
            controls.reason:SetText(complete and "" or plan and T("Incomplete recipe data") or
                panel.hasItem and T("No recipe in guild catalog") or T("Select an item"))
            if complete and plan.mode=="Mixed" then
                local row=plan.rows[offset+1]
                controls.label:SetText(matName(row))
                controls.value:SetText(row.mine.."/"..row.total)
                controls.prev:SetEnabled(offset>0)
                controls.next:SetEnabled(offset+1<#plan.rows)
                controls.less:SetEnabled(row.mine>0)
                controls.more:SetEnabled(row.mine<row.total)
                controls.mix:Show()
            else controls.mix:Hide() end
            return
        end
        if not plan then return end
        local crafts=qty and plan.low>0 and math.ceil(qty/plan.low)
        title:SetText(T("Materials").."  •  "..T(plan.mode))
        summary:SetText(not qty and T("Enter a valid quantity") or not crafts and T("Unknown recipe yield") or
            (key and key:sub(1,1)=="s" and (qty.." enchant"..(qty==1 and "" or "s").."  •  1 cast each")) or
            (crafts.." craft"..(crafts==1 and "" or "s").."  •  "..plan.low..
            (plan.high>plan.low and ("–"..plan.high.." each (minimum used)") or " per craft")))
        for i,slot in ipairs(slots) do
            local row=plan.rows[i+offset]
            slot.row=row
            if row then
                local mat=catalog["i"..row.item]
                slot.icon:SetTexture(mat and mat.icon or (plan.sample and query((C_Item and C_Item.GetItemIconByID) or GetItemIcon,row.item)) or "Interface\\Icons\\INV_Misc_QuestionMark")
                local n=share(row)
                local total=crafts and crafts*row.total
                slot.label:SetText((total and ("×"..total.."  ") or "")..matName(row))
                local detail=T("Need").." "..(total or "?")
                if total then
                    local customer=n and crafts*n or 0
                    local crafter=total-customer
                    if n then detail=T("Customer").." "..customer.."   "..T("Crafter").." "..crafter end
                    local required=panel.customer and customer or crafter
                    if panel.selfCraft or not n then required=total end
                    local bag=query((C_Item and C_Item.GetItemCount) or GetItemCount,row.item,false)
                    local missing=bag and math.max(0,required-bag)
                    slot.value:SetText(T("Bag").." "..(bag or "?"))
                    if required>0 and missing then
                        detail=detail..(missing>0 and ("   |cffff8877"..T("Short").." "..missing.."|r") or "   |cff77ee88"..T("In bags").."|r")
                    end
                else slot.value:SetText("") end
                slot.detail:SetText(detail)
                slot:Show()
            else slot:Hide() end
        end
        footer:SetText(not complete and T("Incomplete data • estimates only") or
            (plan.mode=="Negotiable" or panel.selfCraft) and T("Bag check for the full batch") or
            panel.customer and T("Bag check for the customer share") or T("Bag check for the crafter share"))
        hint:SetText(#plan.rows>#slots and (T("Scroll for more").."   "..(offset+1).."–"..math.min(offset+#slots,#plan.rows).."/"..#plan.rows)
            or T("Per selected quantity"))
    end
    if changed then
        controls=CreateFrame("Frame",nil,f)
        controls:SetPoint("TOPLEFT",22,-292)
        controls:SetSize(446,26)
        controls.reason=textAt(controls,"GameFontHighlightSmall",183,6,261)
        controls.mix=CreateFrame("Frame",nil,controls)
        controls.mix:SetPoint("TOPLEFT",176,0)
        controls.mix:SetSize(270,26)
        panel.controls=controls
        local cycle={Negotiable="Customer",Customer="Crafter",Crafter="Mixed",Mixed="Negotiable"}
        controls.mode=button(controls,0,0,174,"",function()
            if not plan or plan.partial or plan.low<=0 or #plan.rows==0 then return end
            plan.mode=cycle[plan.mode]
            offset=0
            changed()
        end)
        local mix=controls.mix
        controls.label=textAt(mix,"GameFontNormalSmall",26,6,112)
        controls.value=textAt(mix,"GameFontHighlightSmall",187,6,57,"CENTER")
        local function adjust(delta)
            local row=plan.rows[offset+1]
            row.mine=math.min(row.total,math.max(0,row.mine+delta))
            changed()
        end
        controls.prev=button(mix,0,0,24,"<<",function() offset=math.max(0,offset-1) paint() end)
        controls.next=button(mix,138,0,24,">>",function() offset=math.min(#plan.rows-1,offset+1) paint() end)
        controls.less=button(mix,163,0,24,"-",function() adjust(-1) end)
        controls.more=button(mix,245,0,24,"+",function() adjust(1) end)
        controls:Hide()
    end
    for i=1,(compact and 3 or 5) do
        local slot=CreateFrame("Frame",nil,panel)
        slots[i]=slot
        slot:SetPoint("TOPLEFT",14,-firstY-(i-1)*step)
        slot:SetSize(292,rowHeight)
        fill(slot,.06,.04,.02,i%2==1 and .58 or .28)
        slot.icon=inventorySlot(slot,4,2,20)
        slot.label=textAt(slot,"GameFontNormalSmall",29,7,188)
        slot.detail=textAt(slot,"GameFontHighlightSmall",5,26,283)
        slot.value=textAt(slot,"GameFontHighlightSmall",218,7,69,"RIGHT")
    end
    panel:SetScript("OnMouseWheel",function(_,delta)
        offset=math.max(0,math.min(#plan.rows-#slots,offset-delta))
        paint()
    end)
    function panel:refreshBags()
        if self:IsShown() and plan then paint() end
    end
    function panel:reset(o,creating,reading)
        self.demo=not creating and o and o.sample and o.spellID
        key,plan,offset=nil,nil,0
        preferred=o and o.recipeID
        editable=creating
        viewing=reading and o and (o.stage==1 or o.stage==2)
        self.customer=viewing and o.stage==2 and net.owns(o)
        self.selfCraft=viewing and net.owns(o) and (o.stage==1 or net.assigned(o))
        if controls then controls:Hide() end
        local saved=o and book.unpackSupply(o.supply)
        if saved and (o.itemID or o.spellID) then
            plan=saved
            plan.sample=o.sample
            key=o.itemID and "i"..o.itemID or "s"..o.spellID
        end
    end
    function panel:update(entry,n)
        qty=n and n>=1 and n<=9999 and n%1==0 and n or nil
        local item=entry and (entry.id or entry.itemID)
        local spell=entry and entry.spellID
        local demo=spell and (entry.sample or self.demo)
        local nextKey=item and "i"..item or spell and "s"..spell
        if demo and not self.demo then nextKey="demo"..nextKey end
        self.hasItem=entry~=nil
        if key~=nextKey or (revisionAt~=book.change and (not plan or plan.mode=="Negotiable")) then
            key,revisionAt,plan,offset=nextKey,book.change,nil,0
            if demo then
                for _,e in ipairs(B.enchants) do
                    if e.spellID==spell then
                        plan={mode="Negotiable",id=spell,low=1,high=1,sample=true,rows={}}
                        for mat,count in pairs(e.materials) do
                            plan.rows[#plan.rows+1]={item=mat,total=count,mine=0}
                        end
                        table.sort(plan.rows,function(a,b) return a.item<b.item end)
                    end
                end
            elseif key then
                plan=book.recipePlan(item,spell,preferred)
            end
        end
        local show=not not (viewing and plan)
        if self.expanded~=show then
            self.expanded=show
            f:ClearAllPoints()
            f:SetPoint("CENTER",mask,"CENTER",show and -161 or 0,0)
        end
        if show then panel:Show() else panel:Hide() end
        if controls and editable then controls:Show() end
        if show or editable then paint() end
    end
    return panel
end

function book.basket(data)
    local key=UnitGUID("player").."/"..(data==net.data and net.tag or "local")
    db.baskets=db.baskets or {}
    local basket=net.ensure(db.baskets,key)
    net.ensure(basket,"rows",key.."/basket")
    net.ensure(basket,"templates",key.."/templates")
    return basket
end
local function orderDialog(w,data,refresh,examples,request)
    local mask = CreateFrame("Frame",nil,w)
    mask:SetAllPoints(w)
    mask:SetFrameLevel(w:GetFrameLevel()+15)
    mask:EnableMouse(true)
    mask:EnableMouseWheel(true)
    fill(mask,0,0,0,.64,7)
    local f=merchantFrame(mask,490,374,true)
    local heading=textAt(f,"GameFontNormal",123,4,244,"CENTER")
    strip(f,22,32,446,62,.35,.25,.12,"ARTWORK"):SetDrawLayer("ARTWORK",-2)
    strip(f,23,33,444,60,.12,.085,.052,"ARTWORK"):SetDrawLayer("ARTWORK",-1)
    local icon=inventorySlot(f,32,42,42)
    local info=textAt(f,"GameFontHighlightSmall",89,71,245)
    local warning=textAt(f,"GameFontNormal",18,298,454,"CENTER")
    local function field(x,y,width,limit)
        local e=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
        e:SetPoint("TOPLEFT",x,-y)
        e:SetSize(width,24)
        e:SetAutoFocus(false)
        e:SetMaxLetters(limit)
        e:SetScript("OnEscapePressed",function() mask:Hide() end)
        return e
    end
    local name=field(94,39,361,80)
    -- InputBoxTemplate extends five pixels to the left of its edit region.
    local center,halfBox,buttonWidth,buttonGap=110,36,32,6
    local qty=field(center-halfBox+5,121,2*halfBox-5,8)
    qty:SetTextInsets(0,5,0,0)
    qty:SetJustifyH("CENTER")
    local note,displayNote=letterField(f,mask)
    -- Align the two control groups by their centers, including coin art.
    local priceX,priceWidth=210,258
    strip(f,22,100,446,68,.115,.078,.045,"ARTWORK")
    strip(f,203,105,1,58,.42,.29,.12,"ARTWORK")
    local priceLabel=textAt(f,"GameFontNormal",priceX,106,priceWidth,"CENTER")
    local priceValue=textAt(f,"GameFontHighlight",priceX,134,priceWidth,"CENTER")
    local coins={}
    local coinWidth=36
    local size,gap,space=14,5,14
    local total=3*(coinWidth+gap+size)+2*space
    local x=priceX+math.floor((priceWidth-total)/2)
    for i,kind in ipairs({"Gold","Silver","Copper"}) do
        local input=field(x,128,coinWidth,i==1 and 6 or 2)
        input:SetJustifyH("CENTER")
        input:SetTextInsets(3,3,0,0)
        if input.SetNumeric then input:SetNumeric(true) end
        local coin=input:CreateTexture(nil,"OVERLAY")
        coin:SetTexture("Interface\\MoneyFrame\\UI-"..kind.."Icon")
        coin:SetSize(size,size)
        coin:SetPoint("LEFT",input,"RIGHT",gap,0)
        coins[i]=input
        x=x+coinWidth+gap+size+space
    end
    local function readReward()
        local sum=0
        for i,input in ipairs(coins) do
            local value=input:GetText() or ""
            local n=value=="" and 0 or tonumber(value)
            if not value:match("^%d*$") or not n or n>(i==1 and 999999 or 99) then return end
            sum=sum*100+n
        end
        return sum
    end
    local title=textAt(f,"GameFontNormalLarge",89,43,368)
    local caption=textAt(f,"GameFontNormal",25,177,365)
    local quantity=textAt(f,"GameFontNormal",24,106,172,"CENTER")
    local fixed=textAt(f,"GameFontHighlightSmall",24,134,172,"CENTER")
    local hint=textAt(name,"GameFontHighlightSmall",3,6,350)
    hint:SetTextColor(.65,.59,.47)
    hint:SetText(T("Item name or enchant • drag an item here"))
    local rebuild,lookup,menu=itemSearch(f,name,qty,note,data,examples,warning)
    local current,editing,confirming
    local page,history=1,nil
    local function showComment(stamp)
        local entry=history and history[page]
        if not entry then
            caption:SetText(T("Comment"))
            return
        end
        caption:SetText(T("Comments").." "..page.."/"..#history.."   •   "..current.customer..
            "   •   "..duration(stamp-entry.at).."   •   ×"..entry.qty)
    end
    local function turn(delta)
        page=(page-1+delta)%#history+1
        displayNote(history[page].text,false)
        showComment(now())
    end
    local prev=button(f,395,170,32,"<",function() turn(-1) end)
    local nextPage=button(f,430,170,32,">",function() turn(1) end)
    local slider=quantitySlider(f,center-72,148,144)
    local limit,busy=9999,false
    local previewMerge,seenRecipes,seenCatalog,demoChoice,basketIndex
    local demoSerial=0
    local supply=book.supplyPanel(mask,f,function() previewMerge() end)
    f.supply=supply
    local function setAmount(n,source)
        if busy then return end
        busy=true
        n=math.min(limit,math.max(1,math.floor(n+.5)))
        if source~=qty then qty:SetText(tostring(n)) end
        if source~=slider then slider:SetValue(editing and batchPosition(n) or n) end
        if not editing and current then
            supply:update({itemID=current.itemID,spellID=current.spellID},n)
            priceValue:SetText((current.reward or 0)>0 and money(rewardShare(current,n)) or T("Not specified"))
        end
        busy=false
    end
    slider:SetScript("OnValueChanged",function(_,v)
        setAmount(editing and batchQuantity(v) or v,slider)
    end)
    qty:SetScript("OnTextChanged",function()
        local n=tonumber(qty:GetText())
        if n then setAmount(n,qty) end
    end)
    local minus=button(f,center-halfBox-buttonGap-buttonWidth,120,buttonWidth,"-",function() setAmount((tonumber(qty:GetText()) or 1)-1) end)
    local plus=button(f,center+halfBox+buttonGap,120,buttonWidth,"+",function() setAmount((tonumber(qty:GetText()) or 0)+1) end)
    local partial=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
    partial:SetPoint("TOPLEFT",21,-266)
    partial:SetSize(25,25)
    textAt(partial,"GameFontNormal",28,6,186):SetText(T("Allow partial fulfillment"))
    local merge=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
    merge:SetPoint("TOPLEFT",249,-266)
    merge:SetSize(25,25)
    textAt(merge,"GameFontNormal",28,6,190):SetText(T("Merge with existing order"))
    local priority=CreateFrame("CheckButton","CraftsmensTerraceGuildOrder",f,"UICheckButtonTemplate")
    priority:SetPoint("TOPLEFT",345,-65)
    priority:SetSize(25,25)
    textAt(priority,"GameFontNormal",27,6,98):SetText(T("Guild Order"))
    priority:Hide()
    local function draftFor(match,amount)
        local marked=priority:GetChecked() and true or nil
        return {item=match.title,qty=amount,reward=readReward(),note=note:GetText():gsub("\r\n?","\n"),customer=UnitName("player"),
            guild=marked,guildName=marked and GetGuildInfo and GetGuildInfo("player") or nil,
            partial=not not partial:GetChecked(),itemID=match.id,spellID=match.spellID,supply=supply:pack(),
            icon=match and match.icon or "Interface\\Icons\\INV_Misc_Note_01"}
    end
    previewMerge=function()
        if not editing then return end
        -- Keep the full gold amount visible when the edit box scrolls.
        local gold=coins[1]:GetText() or ""
        priceLabel:SetText(#gold>=4 and (T("Total reward").."  ("..gold.."g)") or T("Total reward"))
        local item=(name:GetText() or ""):match("^%s*(.-)%s*$")
        if name:GetText()=="" then hint:Show() else hint:Hide() end
        local match=lookup(item)
        quantity:SetText(match and match.spellID and T("Applications") or T("Quantity"))
        supply:update(match,tonumber(qty:GetText()))
        seenRecipes,seenCatalog=book.change,revision
        icon:SetTexture(match and match.icon or "Interface\\Icons\\INV_Misc_Note_01")
        demoChoice=match and match.sample
        if not current then
            info:SetText(basketIndex and T("Basket draft  •  Not published") or demoChoice and "Demo only  •  Resets on reload" or
                ((net.data and T("Shared with guild").."  •  " or T("Local").."  •  ")..UnitName("player")))
            if demoChoice then merge:Hide() priority:Hide() else merge:Show() end
        end
        if demoChoice then
            warning:SetText(current and T("Use New Order to try a demo enchant.") or "Demo only. Nothing will be sent to the guild.")
            return
        end
        if current then warning:SetText("") return end
        local n=tonumber(qty:GetText())
        local target
        if merge:GetChecked() and match and readReward() and qty:GetText():match("^%d+$") and n and n>0 then
            target=mergeTarget(data.orders,draftFor(match,n))
        end
        warning:SetText(target and (T("Open").." #"..displayID(target.id).."    "..target.qty.." + "..n.." = "..(target.qty+n)) or "")
    end
    for _,input in ipairs({name,qty,coins[1],coins[2],coins[3]}) do input:HookScript("OnTextChanged",previewMerge) end
    merge:SetScript("OnClick",previewMerge)
    priority:SetScript("OnClick",previewMerge)
    partial:SetScript("OnClick",previewMerge)
    local timing={}
    for i=1,3 do timing[i]=textAt(f,"GameFontHighlightSmall",15+153*(i-1),272,153,"CENTER") end
    local function updateTiming(stamp)
        if editing and not current and not menu:IsShown() and
            (seenRecipes~=book.change or seenCatalog~=revision) then previewMerge() end
        supply:refreshBags()
        if editing and not demoChoice and officerAccess() then priority:Show() else priority:Hide() end
        if current and not editing then showComment(stamp) end
        if current then
            local o=current
            info:SetText(o.customer..(o.crafter and " > "..o.crafter or "")..
                "   |   "..T("Total").." "..duration((o.finished or stamp)-o.posted))
        end
        for i,label in ipairs(timing) do
            if current and not editing and i<=current.stage then
                local color=i==current.stage and "|cffffcc44" or "|cffdddddd"
                label:SetText(color..B.columns[i].." "..duration(phaseTime(current,i,stamp)).."|r")
            else label:SetText("") end
        end
    end
    local primary,secondary,edit,duplicate,close,addToBasket
    local function arrangeActions()
        local extra=editing and not current and 28 or 0
        f:SetHeight(374+extra)
        f.divider:ClearAllPoints()
        f.divider:SetPoint("TOPLEFT",14,-320-extra)
        warning:ClearAllPoints()
        warning:SetPoint("TOPLEFT",18,-298-extra)
        local actions={primary}
        if addToBasket:IsShown() then actions[#actions+1]=addToBasket end
        if secondary:IsShown() then actions[#actions+1]=secondary end
        if edit:IsShown() then actions[#actions+1]=edit end
        actions[#actions+1]=close
        local gap=#actions==4 and 4 or 10
        local width=(#actions-1)*gap
        for _,action in ipairs(actions) do width=width+action:GetWidth() end
        local x=math.floor((490-width)/2)
        for _,action in ipairs(actions) do
            action:ClearAllPoints()
            action:SetPoint("TOPLEFT",x,-333-extra)
            x=x+action:GetWidth()+gap
        end
    end
    local function open(o,mode,index)
        basketIndex=index
        mask.root=mode~="copy" and o and o.root or nil
        if not mode or mode=="new" then page=1 end
        history=not basketIndex and commentsFor(data,o)
        local selected=history and history[page]
        if not mode and history and #history>1 then prev:Show() nextPage:Show()
        else prev:Hide() nextPage:Hide() end
        current,editing,confirming = o,mode~=nil,false
        menu:Hide()
        mask:Show()
        warning:SetText("")
        local creating = not o or mode=="copy" or basketIndex~=nil
        if creating then current=nil end
        priority:SetChecked(o and (basketIndex or not creating) and o.guild or false)
        if creating then merge:Show() merge:SetChecked(not basketIndex or not o or o.merge~=false) else merge:Hide() end
        if creating and not basketIndex then addToBasket:Show() else addToBasket:Hide() end
        if not editing and not o.sample then duplicate:Show() else duplicate:Hide() end
        updateTiming(now())
        heading:SetText(basketIndex and T("Basket Item") or creating and T("New Order") or (editing and T("Edit Order") or
            ((net.priority(o) and T("Guild").." " or (o.sample and "Sample " or "")).."#"..displayID(o.id).."   "..B.columns[o.stage])))
        if creating then info:SetText((net.data and T("Shared with guild").."  •  " or T("Local").."  •  ")..UnitName("player")) end
        priceLabel:SetText(editing and T("Total reward") or T("Reward"))
        if editing then priceValue:Hide() else priceValue:Show() end
        local reward=o and o.reward or 0
        for i,input in ipairs(coins) do
            local n=math.floor(reward/100^(3-i))
            if i>1 then n=n%100 end
            input:SetText(n>0 and tostring(n) or "")
            if editing then input:Show() else input:Hide() end
        end
        name:SetText(o and o.item or "")
        displayNote(basketIndex and o and o.note or selected and selected.text or (editing and "" or T("No comment")),editing)
        name:SetCursorPosition(0)
        limit=editing and 9999 or o.qty
        busy=true
        slider:SetMinMaxValues(editing and 0 or 1,editing and travel or math.max(2,limit))
        busy=false
        setAmount(o and o.qty or 1)
        local adjustable=editing or (limit>1 and o.partial~=false)
        quantity:SetText(editing and T("Quantity") or (adjustable and (T("Qty /").." "..limit) or T("Quantity")))
        for _,control in ipairs({slider,minus,plus,qty}) do
            if adjustable then control:Show() else control:Hide() end
        end
        if adjustable then fixed:Hide()
        else
            fixed:SetText(limit..(limit>1 and "  •  "..T("Full order only") or ""))
            fixed:Show()
        end
        if editing then
            caption:SetText(selected and (T("Comment").." "..page.."/"..#history) or T("Comment"))
            name:Show()
            title:Hide()
            partial:Show()
            partial:SetChecked(not o or o.partial~=false)
            rebuild(o or {})
            supply:reset(o,creating)
            previewMerge()
            primary:SetText(basketIndex and (o and T("Save Item") or T("Add Item")) or creating and T("Create Order") or T("Save"))
            primary:SetEnabled(true)
            secondary:Hide()
            edit:Hide()
            name:SetFocus()
        else
            supply:reset(o,false,true)
            supply:update({itemID=o.itemID,spellID=o.spellID},o.qty)
            hint:Hide()
            name:Hide()
            icon:SetTexture(orderIcon(o))
            title:SetText(loc.display(o))
            title:Show()
            partial:Hide()
            primary:SetText(B.action(o))
            primary:SetEnabled(net.can(o,true))
            secondary:SetText(B.secondary[o.stage])
            if (o.sample and o.stage==1) or not net.can(o,false) then secondary:Hide() else secondary:Show() end
            if o.spellID then
                quantity:SetText(adjustable and (T("Casts /").." "..limit) or T("Applications"))
                warning:SetText(o.stage==3 and T("Confirm only after the enchant is applied.") or
                    T("Meet in person. Use the non-traded slot for the gear."))
            elseif o.stage==3 then warning:SetText(T("Confirming receipt archives the selected quantity.")) end
            if not o.sample and o.stage==1 and net.can(o,false) and (not o.guild or officerAccess()) then edit:Show() else edit:Hide() end
        end
        arrangeActions()
    end
    local function apply(first,toBasket)
        local o=current
        if editing then
            if o and (not net.valid(o) or not net.can(o,false)) then
                warning:SetText(T("Order changed or action not allowed."))
                return
            end
            local item = name:GetText():match("^%s*(.-)%s*$")
            local amount = tonumber(qty:GetText())
            if not readReward() then
                warning:SetText(T("Enter up to 999999 gold and 0–99 silver or copper."))
                return
            end
            if item=="" or item:find("[|%c]") or not plainComment(note:GetText():gsub("\r\n?","\n")) then
                warning:SetText(T("Enter a name and use plain text only."))
                return
            end
            if not qty:GetText():match("^%d+$") or not amount or amount<1 or amount>9999 then
                warning:SetText(T("Enter a whole quantity from 1 to 9999."))
                return
            end
            local match,reason=lookup(item)
            if not match and not reason then match,reason=clientEntry(item) end
            if not match then
                menu:Hide()
                warning:SetText(reason or T("Unknown name. Choose a suggestion or drag a bag item."))
                name:SetFocus()
                name:HighlightText()
                return
            end
            supply:update(match,amount)
            local draft=draftFor(match,amount)
            if match.sample then
                if toBasket or basketIndex then warning:SetText(T("Demo recipes cannot be added to the basket.")) return end
                if o then warning:SetText(T("Use New Order to try a demo enchant.")) return end
                demoSerial=demoSerial+1
                local id="Demo"..demoSerial
                draft.id,draft.root,draft.stage,draft.posted,draft.sample=id,id,1,now(),true
                draft.item=draft.item:gsub(" %[Demo%]$","")
                draft.guild,draft.guildName=nil,nil
                table.insert(examples,1,draft)
                if data.mine then say(T("Turn off My Orders to see sample cards.")) end
                mask:Hide()
                refresh(draft)
                return
            end
            if draft.supply and not book.unpackSupply(draft.supply) then
                warning:SetText(T("Recipe too large. Choose Negotiable."))
                return
            end
            if o and o.supply and (o.itemID~=draft.itemID or o.spellID~=draft.spellID or o.supply~=draft.supply) then
                warning:SetText(T("Use Duplicate to change agreed materials or item."))
                return
            end
            item=draft.item
            if (draft.guild or (o and o.guild)) and not officerAccess() then
                warning:SetText(T("Guild orders require officer access."))
                return
            end
            if o and o.guildName and (not GetGuildInfo or GetGuildInfo("player")~=o.guildName) then
                warning:SetText(T("This order belongs to another guild."))
                return
            end
            remember(match.id or match.spellID,item,match.icon,match.spellID)
            if toBasket or basketIndex then
                local rows=book.basket(data).rows
                draft.merge=not not merge:GetChecked()
                local i=basketIndex and basketIndex>0 and basketIndex or #rows+1
                rows[i]=draft
                mask:Hide()
                if w.basket then w.basket:update(i) end
                if not basketIndex then say(T("Added to basket:").." "..item.." ×"..amount.." ("..#rows..")") end
                return
            end
            if not o then
                local target,merged,reason=book.place(data,draft,merge:GetChecked())
                if not target then warning:SetText(reason) return end
                mask:Hide()
                refresh(target)
                if merged then say(T("Added").." "..amount.." to #"..displayID(target.id)..". "..T("Open:").." "..target.qty) end
                return
            elseif itemKey(o)~=itemKey(draft) or (not o.guild)~=(not draft.guild) then
                for _,part in ipairs(data.orders) do
                    if part~=o and part.root==o.root then
                        warning:SetText(T("Split order: use Duplicate to change the item or guild flag."))
                        return
                    end
                end
            end
            local staged=book.stage(data,o.root)
            local notes=staged.comments[o.root]
            local entry=notes[page]
            local text=draft.note:match("^%s*(.-)%s*$")
            if not entry or text~=entry.text then
                if entry then table.remove(notes,page) end
                addComment(staged,o.root,text,entry and entry.qty or amount,entry and entry.at or now())
            end
            local row={}
            for k,v in pairs(o) do row[k]=v end
            row.reward,row.supply=draft.reward,draft.supply
            row.item,row.qty=item,amount
            row.spellID=draft.spellID
            row.guild,row.guildName=draft.guild,draft.guildName
            row.partial,row.itemID,row.icon=draft.partial,draft.itemID,draft.icon
            if data==net.data then
                local ok,reason=net.publish(data,row,o.qty,o.reward,notes)
                if not ok then warning:SetText(reason or T("Order rejected. Check the draft and journal.")) return end
            else
                data.comments[o.root]=#notes>0 and notes or nil
                for k in pairs(o) do o[k]=row[k] end
                for k,v in pairs(row) do o[k]=v end
            end
        else
            if not first and o.stage==1 and not confirming then
                confirming=true
                warning:SetText(T("Click again to cancel all").." "..o.qty.." "..T("open units."))
                return
            end
            local amount=tonumber(qty:GetText())
            if not first and o.stage==1 then amount=o.qty
            elseif not qty:GetText():match("^%d+$") or not amount or amount<1 or amount>limit then
                warning:SetText(T("Enter a whole quantity from 1 to").." "..limit..".")
                return
            end
            mask:Hide()
            request(o,first,amount)
            return
        end
        mask:Hide()
        refresh(o)
    end
    primary=button(f,19,333,140,"",function() apply(true) end)
    addToBasket=button(f,163,333,140,T("Add to Basket"),function() apply(true,true) end)
    secondary=button(f,162,333,135,"",function() apply(false) end)
    edit=button(f,300,333,68,T("Edit"),function() open(current,"edit") end)
    duplicate=button(f,360,66,100,T("Duplicate"),function() open(current,"copy") end)
    close=button(f,371,333,100,T("Close"),function() mask:Hide() end)
    qty:SetScript("OnTabPressed",function() if editing then coins[1]:SetFocus() else qty:ClearFocus() end end)
    note:SetScript("OnTabPressed",function() name:SetFocus() end)
    for i,input in ipairs(coins) do
        local nextField=coins[i+1] or note
        input:SetScript("OnTabPressed",function() nextField:SetFocus() end)
    end
    mask:SetScript("OnHide",function()
        name:ClearFocus()
        qty:ClearFocus()
        note:ClearFocus()
        for _,input in ipairs(coins) do input:ClearFocus() end
    end)
    mask:Hide()
    return open,mask,updateTiming
end
-- Group headers and totals are rebuilt from the ledger and never saved as orders.
local function summarize(totals,o)
    local t=totals[o.root]
    if not t then
        t={0,0,0,0,0,0,total=0}
        totals[o.root]=t
    end
    t[o.stage]=t[o.stage]+o.qty
    t.total=t.total+o.qty
end
local function workCards(col,changed)
    local buckets,ordered={},{}
    for _,o in ipairs(col.items) do
        local candidates=buckets[o.root] or {}
        buckets[o.root]=candidates
        local parts
        for _,candidate in ipairs(candidates) do
            if sameWork(candidate[1],o) then parts=candidate break end
        end
        if not parts then
            parts={}
            table.insert(candidates,parts)
            table.insert(ordered,parts)
        end
        table.insert(parts,o)
    end
    col.items={}
    for _,parts in ipairs(ordered) do
        local card=parts[1]
        if #parts>1 then
            table.sort(parts,oldestFirst)
            card={parts=parts}
            for key,value in pairs(parts[1]) do card[key]=value end
            card.id,card.qty,card.reward=card.root,0,0
            for _,part in ipairs(parts) do
                card.qty=card.qty+part.qty
                card.reward=card.reward+(part.reward or 0)
                if changed==part then changed=card end
            end
        end
        table.insert(col.items,card)
    end
    return changed
end
local function groupRows(col,changed)
    local byKey,ordered={},{}
    for _,o in ipairs(col.items) do
        local scope=o.guild and ("guild:"..(o.guildName or "")..":") or "personal:"
        if o.guild and not net.priority(o) then scope="unconfirmed:"..scope end
        local key=(o.sample and "demo:" or "local:")..scope..itemKey(o)
        local g=byKey[key]
        if not g then
            g={key=key,item=o.item,itemID=o.itemID,spellID=o.spellID,icon=orderIcon(o),qty=0,members={},customers={},count=0,sample=o.sample,guild=o.guild}
            byKey[key]=g
            table.insert(ordered,g)
        end
        table.insert(g.members,o)
        g.qty=g.qty+o.qty
        g.reward=(g.reward or 0)+(o.reward or 0)
        local customer=o.customerGUID or o.customer
        if not g.customers[customer] then
            g.customers[customer]=true
            g.count=g.count+1
        end
        if o==changed then col.expanded[key]=true end
    end
    col.items={}
    for _,g in ipairs(ordered) do
        if g.count>1 then
            g.expanded=col.expanded[g.key]
            table.insert(col.items,g)
        end
        if g.count==1 or g.expanded then
            for _,o in ipairs(g.members) do table.insert(col.items,o) end
        end
    end
end
local function guildFlag(card)
    local flag=CreateFrame("Frame",nil,card)
    flag:SetSize(22,27)
    flag:SetScale(.8)
    flag:SetPoint("TOPLEFT",card,"TOPLEFT",5,-5)
    flag:EnableMouse(false)
    -- Feather the five edges independently, including the two sides of the notch.
    local function edge(x,y,length,angle)
        for i,alpha in ipairs({.21,.15,.10,.064,.038,.018}) do
            local glow=flag:CreateTexture(nil,"BACKGROUND")
            glow:SetPoint("CENTER",flag,"TOPLEFT",x,-y)
            glow:SetSize(length+i*.65,2.5*i)
            glow:SetRotation(angle)
            glow:SetColorTexture(1,.65,.12,alpha)
            glow:SetBlendMode("ADD")
        end
    end
    edge(11,0,22,0)
    edge(0,13.5,27,math.pi/2)
    edge(22,13.5,27,math.pi/2)
    local slope=math.atan(6/11)
    edge(5.5,24,math.sqrt(157),slope)
    edge(16.5,24,math.sqrt(157),-slope)

    -- Sample the live button's UVs, including when its art lives in an atlas.
    local button=GuildMicroButton
    local normal=button and button.GetNormalTexture and button:GetNormalTexture()
    local texture=normal and normal:GetTexture()
    local uv=texture and {normal:GetTexCoord()}
    local function point(x,y)
        local u,v=.25+x*.5/22,.19+y*.62/27
        return uv[1]+(uv[5]-uv[1])*u+(uv[3]-uv[1])*v,
               uv[2]+(uv[6]-uv[2])*u+(uv[4]-uv[2])*v
    end
    local function block(x,y,width,height,level,r,g,b)
        local t=flag:CreateTexture(nil,"BORDER")
        t:SetDrawLayer("BORDER",level)
        t:SetPoint("TOPLEFT",flag,"TOPLEFT",x,-y)
        t:SetSize(width,height)
        t:SetColorTexture(r,g,b,1)
    end
    -- Opaque cloth and an anvil remain visible even if the client returns
    -- transparent pixels or the micro menu is replaced by another addon.
    block(6,7,11,2,1,1,.84,.38)
    block(8,9,7,2,1,.93,.65,.22)
    block(10,11,3,3,1,.93,.65,.22)
    block(7,14,9,2,1,1,.79,.32)
    local function cloth(x,y,width,height)
        block(x,y,width,height,0,.35,.10,.59)
        if not uv or #uv~=8 then return end
        local t=flag:CreateTexture(nil,"ARTWORK")
        t:SetPoint("TOPLEFT",flag,"TOPLEFT",x,-y)
        t:SetSize(width,height)
        t:SetTexture(texture)
        local ul,ut=point(x,y)
        local ll,lb=point(x,y+height)
        local ur,rt=point(x+width,y)
        local lr,rb=point(x+width,y+height)
        t:SetTexCoord(ul,ut,ll,lb,ur,rt,lr,rb)
    end
    cloth(0,0,22,21)
    for i=0,5 do
        local width=11*(5.5-i)/6
        cloth(0,21+i,width,1)
        cloth(22-width,21+i,width,1)
    end
    return flag
end
-- Built on first use so catalog controls never take focus from an order.
function book.window(w,open,mode,highlightTab)
    local page=CreateFrame("Frame",nil,w)
    page:SetPoint("TOPLEFT",16,-54)
    page:SetSize(815,484)
    page:SetFrameLevel(w:GetFrameLevel()+12)
    page:EnableMouse(true)
    fill(page,.085,.062,.044,1)
    parchment(page,2,.18)
    local filter,chosen="*",nil
    local search=CreateFrame("EditBox",nil,page,"InputBoxTemplate")
    search:SetPoint("TOPLEFT",85,-7)
    search:SetSize(350,24)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    textAt(page,"GameFontNormal",12,12,70):SetText(T("Search"))
    local available=CreateFrame("CheckButton",nil,page,"UICheckButtonTemplate")
    available:SetPoint("TOPLEFT",462,-6)
    available:SetSize(26,26)
    local availableLabel=textAt(page,"GameFontNormalSmall",490,13,180)
    local scan=textAt(page,"GameFontHighlightSmall",8,420,795)
    local build,order,details,recipeID
    local function list(x,width,rows)
        local pane=CreateFrame("Frame",nil,page)
        pane:SetPoint("TOPLEFT",x,-40)
        pane:SetSize(width,370)
        fill(pane,.36,.26,.13,1)
        fill(pane,.064,.047,.031,1,1,"BORDER")
        parchment(pane,2,.17)
        strip(pane,1,1,width-2,29,.18,.125,.075,"ARTWORK")
        local header=textAt(pane,"GameFontNormal",9,9,width-18)
        local counter=textAt(pane,"GameFontHighlightSmall",6,350,width-12,"CENTER")
        local entries,buttons,offset={},{},0
        local function paint()
            offset=math.max(0,math.min(offset,#entries-rows))
            for i,b in ipairs(buttons) do
                local e=entries[offset+i]
                b.row=e
                if e then
                    b.bg:SetColorTexture(.64,.42,.12,e.selected and .48 or (i%2==0 and .08 or 0))
                    b.icon:SetTexture(e.icon)
                    b.label:SetPoint("LEFT",e.icon and 34 or 8,0)
                    b.label:SetWidth(width-(e.icon and 46 or 20)-(e.right and 62 or 0))
                    b.label:SetText(e.label)
                    b.right:SetText(e.right or "")
                    b:Show()
                else b:Hide() end
            end
            counter:SetText(#entries>rows and ((offset+1).." - "..math.min(#entries,offset+rows).." / "..#entries) or "")
        end
        local function scroll(_,delta) offset=offset-delta*3 paint() end
        pane:EnableMouseWheel(true)
        pane:SetScript("OnMouseWheel",scroll)
        for i=1,rows do
            local b=CreateFrame("Button",nil,pane)
            b:SetPoint("TOPLEFT",2,-32-(i-1)*31)
            b:SetSize(width-4,30)
            b.bg=fill(b,.3,.2,.12,.1)
            b.hover=fill(b,1,.78,.25,.14,0,"ARTWORK")
            b.hover:Hide()
            b.icon=b:CreateTexture(nil,"ARTWORK")
            b.icon:SetSize(24,24)
            b.icon:SetPoint("LEFT",4,0)
            b.label=textAt(b,"GameFontHighlightSmall",0,0,width-10)
            b.label:ClearAllPoints()
            b.right=textAt(b,"GameFontNormalSmall",width-75,9,64,"RIGHT")
            b:EnableMouseWheel(true)
            b:SetScript("OnMouseWheel",scroll)
            b:SetScript("OnClick",function(self) if self.row and self.row.click then self.row.click() end end)
            b:SetScript("OnEnter",function(self)
                local e=self.row
                if not e then return end
                if e.click then self.hover:Show() end
                if e.id and GameTooltip.SetItemByID then
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetItemByID(e.id)
                    GameTooltip:Show()
                elseif e.updated then
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetText(T("Last change:").." "..duration(now()-e.updated).." "..T("ago"))
                    GameTooltip:Show()
                end
            end)
            b:SetScript("OnLeave",function(self)
                self.hover:Hide()
                if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            end)
            buttons[i]=b
        end
        return function(title,items,reset)
            entries=items
            if reset then offset=0 end
            header:SetText(title)
            paint()
        end
    end
    local left=list(1,188,10)
    local middle=list(195,315,10)
    local right=list(516,298,10)
    local function sorted(map)
        local out={}
        for _,e in pairs(map) do out[#out+1]=e end
        table.sort(out,function(a,b)
            if (a.total~=nil)~=(b.total~=nil) then return a.total~=nil end
            if a.label==b.label then return a.key<b.key end
            return a.label<b.label
        end)
        return out
    end
    local function itemRow(e)
        return {id=e.id,icon=e.icon or "Interface\\Icons\\INV_Misc_QuestionMark",label=loc.display(e)}
    end
    local function selectFilter(key)
        filter,chosen=key,nil
        build(true)
    end
    local function selectItem(e)
        search:SetText(e.title)
        filter,chosen="*",nil
        available:SetChecked(false)
        build(true)
    end
    local function showDetails(row,reset)
        local content={}
        order=nil
        if row then
            local e,r=row.item,row.recipe
            order,recipeID=e,row.recipeID
            content[1]=itemRow(e)
            if r then
                local yield=r.low>0 and (r.low..(r.high>r.low and ("-"..r.high) or "")) or "?"
                content[#content+1]={label="|cffffd100"..T(row.trade).."|r",right=e.spellID and ("Spell #"..e.spellID) or "×"..yield}
                content[#content+1]={label=e.spellID and "|cffffd100"..T("Reagents per cast").."|r" or "|cffffd100"..T("Reagents per craft").."|r",right=T("Bag / req.")}
                local mats={}
                for id,n in pairs(r.materials) do
                    local mat=catalog["i"..id]
                    local line=mat and itemRow(mat) or {id=id,label=(e.sample and B.demoMats[id]) or "Item #"..id}
                    local count=query((C_Item and C_Item.GetItemCount) or GetItemCount,id,false)
                    local color=count and (count>=n and "77ff88" or "ff7777") or "cccccc"
                    line.right="|cff"..color..(count or "?").." / "..n.."|r"
                    line.key=id
                    if mat then line.click=function() selectItem(mat) end end
                    mats[id]=line
                end
                for _,line in ipairs(sorted(mats)) do content[#content+1]=line end
                if r.partial or not next(mats) then content[#content+1]={label="|cffc0a985"..T("Incomplete reagent data").."|r"} end
            else content[#content+1]={label=professionLabel(e) or T("No recipe recorded")} end
            content[#content+1]={label="|cffffd100"..T("Craftsmen").." ("..(row.total or 0)..")|r"}
            if not row.total then content[#content+1]={label="No known craftsmen"} end
            for _,t in ipairs(row.people) do
                local active=book.active(t.guid)
                content[#content+1]={label=(active and "|cff83ff87" or "|cffc0b4a2")..t.name.."|r",
                    right=t.rank>0 and (t.rank.."/"..t.cap) or "",updated=t.at,
                    click=function() mode="Craftsmen" highlightTab(mode) selectFilter(t.guid) end}
            end
        else
            content[1]={label=T("Open a profession to scan recipes.")}
            content[2]={label=T("Clear filters to see more items.")}
        end
        right(T("Details"),content,reset)
        details:SetEnabled(order~=nil)
    end
    local lastChange,lastRevision
    build=function(reset,newSelection)
        lastChange,lastRevision=book.change,revision+loc.translations
        local q=searchLower(search:GetText() or ""):match("^%s*(.-)%s*$")
        local filters,recipes,covered,skills={},{},{},{}
        local byName=mode=="Craftsmen"
        if byName then available:Hide() else available:Show() end
        availableLabel:SetText(T(byName and "Public profiles" or "Known craftsmen only"))
        local function addFilter(key,label)
            if not label or filters[key] then return end
            filters[key]={key=key,label=label,selected=filter==key,click=function() selectFilter(key) end}
        end
        for _,t in pairs(book.directory()) do
            local public=t.name~="-"
            local key=byName and t.guid or t.label
            if not byName or public then addFilter(key,byName and t.name or T(t.label)) end
            if byName and public and key==filter then
                local rank=t.rank>0 and (" "..t.rank.."/"..t.cap) or ""
                skills[#skills+1]=T(t.label)..rank
            end
            for id,r in pairs(t.recipes) do
                local entry=(r.output>0 and "i"..r.output or "s"..id)
                local e=catalog[entry]
                if e and (e.orderable or e.spellID) then
                    covered[entry]=true
                    local k=entry.."/"..id
                    local row=recipes[k]
                    if not row then
                        row=itemRow(e)
                        row.item,row.key,row.people,row.trade,row.recipeID=e,k,{},t.label,id
                        recipes[k]=row
                    end
                    if not row.updated or row.updated<t.at then row.recipe,row.updated=r,t.at end
                    row.total=(row.total or 0)+1
                    if book.active(t.guid) then row.active=(row.active or 0)+1 end
                    if public then row.people[#row.people+1]=t end
                    if (not byName or public) and (filter=="*" or filter==key) then row.include=true end
                end
            end
        end
        if byName and filter~="*" and not filters[filter] then
            -- A selected public profile can disappear while this page is open.
            filter,chosen="*",nil
            for _,row in pairs(recipes) do row.include=#row.people>0 end
        end
        if mode=="Catalog" and not available:GetChecked() then
            if not db.preview.hidden then
                local label="Enchanting [Demo]"
                addFilter(label,label)
                if filter=="*" or filter==label then
                    for _,e in ipairs(B.enchants) do
                        local entry=B.demoEntry(e)
                        local k="demo"..e.spellID
                        recipes[k]={item=entry,key=k,label=entry.title,icon=entry.icon,people={},include=true,
                            trade=label,recipeID=e.spellID,recipe={low=1,high=1,materials=e.materials}}
                    end
                end
            end
            for k,e in pairs(catalog) do
                if not covered[k] and (e.orderable or e.spellID) then
                    local source=gatheredBy[e.id]
                    if source then addFilter(source,source) end
                    for _,role in ipairs({"createdBy","usedBy"}) do
                        for label in pairs(e[role] or {}) do addFilter(label,label) end
                    end
                    if filter=="*" or source==filter or (e.createdBy and e.createdBy[filter]) or (e.usedBy and e.usedBy[filter]) then
                        local row=itemRow(e)
                        row.item,row.key,row.people,row.include=e,k,{},true
                        recipes[k]=row
                    end
                end
            end
        end
        local options=sorted(filters)
        table.insert(options,1,{label=mode=="Craftsmen" and T("All craftsmen") or T("All professions"),
            selected=filter=="*",click=function() selectFilter("*") end})
        left(T(mode),options,false)
        local items,selected={},nil
        for _,row in ipairs(sorted(recipes)) do
            local matches=q=="" or searchLower(row.label):find(q,1,true) or searchLower(row.item.title):find(q,1,true)
            if not matches and mode=="Craftsmen" then
                for _,person in ipairs(row.people) do
                    if person.name:lower():find(q,1,true) or person.label:lower():find(q,1,true) then matches=true break end
                end
            end
            if row.include and matches then
                table.sort(row.people,function(a,b) return a.name<b.name end)
                row.right=row.total and ((row.active or 0).."/"..row.total) or ""
                items[#items+1]=row
                row.click=function() chosen=row.key build(false,true) end
                if row.key==chosen then selected=row end
            end
        end
        selected=selected or items[1]
        if selected then chosen=selected.key selected.selected=true end
        middle(T("Items").." ("..#items..")",items,reset)
        showDetails(selected,reset or newSelection)
        table.sort(skills)
        scan:SetText(#skills>0 and table.concat(skills,"   •   ") or
            ("Open your profession to scan.  •  Green = recent Terrace activity  •  "..(scanStatus or "idle")))
    end
    search:SetScript("OnTextChanged",function(_,user) if user then chosen=nil build(true) end end)
    search:SetScript("OnEscapePressed",function(self) self:ClearFocus() page:Hide() end)
    available:SetScript("OnClick",function() build(true) end)
    button(page,695,6,112,T("Clear"),function() search:SetText("") available:SetChecked(false) selectFilter("*") end)
    function page:switchTo(label)
        search:ClearFocus()
        if mode~=label then
            mode,filter,chosen=label,"*",nil
            search:SetText("")
        end
        if self:IsShown() then build(true) else self:Show() end
    end
    details=button(page,654,451,154,T("New Order"),function()
        if not order then return end
        page:Hide()
        open({item=order.title,qty=1,icon=order.icon,itemID=order.id,spellID=order.spellID,recipeID=recipeID},"copy")
    end)
    page:SetScript("OnHide",function() search:ClearFocus() highlightTab("Orders") end)
    page:SetScript("OnShow",function() build(false) end)
    local nextPaint,nextActivity=0,GetTime()+15
    page:SetScript("OnUpdate",function()
        local t=GetTime()
        if t<nextPaint then return end
        nextPaint=t+.3
        if lastChange~=book.change or lastRevision~=revision+loc.translations or t>=nextActivity then
            nextActivity=t+15
            build(false)
        end
    end)
    page:Show()
    build(true)
    return page
end

-- A bag stack and an outstanding request can each cover the workload once.
-- Group split parts as the board does before rounding a batch up to casts.
function book.workload(data,negotiable)
    local work={items={},materials={},unknown=0,waiting=0,ready=0,blocked=0}
    local needs,ordered,plans={},{},{}
    for _,o in ipairs(data.orders) do
        if not o.sample and o.stage<=3 then
            if o.stage>=2 and net.assigned(o) then
                work.items[#work.items+1]=o
            end
            if net.owns(o) and not o.guild and not o.spellID and not net.assigned(o) then
                local key=itemKey(o)
                ordered[key]=(ordered[key] or 0)+o.qty
            end
        end
    end
    workCards(work)
    table.sort(work.items,function(a,b)
        if a.stage~=b.stage then return a.stage<b.stage end
        return oldestFirst(a,b)
    end)
    work.labels={}
    for i,o in ipairs(work.items) do
        local label
        if o.stage==3 then
            label="|cffc599ff"..T("Ready").."|r"
            work.ready=work.ready+1
        elseif net.pending(o) then
            label=T("Pending")
            work.waiting=work.waiting+1
        else
            local plan=book.unpackSupply(o.supply)
            if not o.supply then
                local key=itemKey(o)
                if plans[key]==nil then plans[key]=book.recipePlan(o.itemID,o.spellID) or false end
                plan=plans[key]
            end
            if not plan or plan.partial or plan.low<1 or #plan.rows==0 then
                label="|cffffa275"..T("No full recipe").."|r"
                work.unknown=work.unknown+1
            else
                local casts=math.ceil(o.qty/plan.low)
                label=T(plan.mode)
                if net.owns(o) then label=T("Self") end
                if plan.mode~="Negotiable" or negotiable or net.owns(o) then
                    for _,r in ipairs(plan.rows) do
                        local n=casts*(r.total-(net.owns(o) and 0 or r.mine))
                        if n>0 then needs[r.item]=(needs[r.item] or 0)+n end
                    end
                end
            end
        end
        work.labels[i]=label
    end
    for id,need in pairs(needs) do
        local e,reason=readItem(id)
        local bag=query((C_Item and C_Item.GetItemCount) or GetItemCount,id,false)
        local name=e and e.title or itemDetails(id) or "Item #"..id
        local incoming=(ordered["id:"..id] or 0)+(e and ordered["name:"..name:lower()] or 0)
        local missing=bag and math.max(0,need-bag-incoming)
        local row={id=id,name=name,need=need,bag=bag,incoming=incoming,missing=missing,
            icon=e and e.icon,canOrder=e and missing and missing>0 and missing<=9999}
        if not missing or (missing>0 and not row.canOrder) then
            work.blocked=work.blocked+1
            row.reason=reason or (not bag and "Bag count unavailable." or "Over 9999. Split into smaller orders.")
        end
        work.materials[#work.materials+1]=row
    end
    table.sort(work.materials,function(a,b)
        if a.name==b.name then return a.id<b.id end
        return a.name<b.name
    end)
    return work
end

function book.workshop(w,data,open,refresh)
    local page=CreateFrame("Frame",nil,w)
    page:SetPoint("TOPLEFT",16,-54)
    page:SetSize(815,484)
    page:SetFrameLevel(w:GetFrameLevel()+12)
    page:EnableMouse(true)
    fill(page,.085,.062,.044,1)
    parchment(page,2,.23)
    local function label(x,y,width,s,font,align)
        local f=textAt(page,font or "GameFontNormalSmall",x,y,width,align)
        f:SetText(s)
        return f
    end
    label(12,12,790,T("Workshop").."  •  "..UnitName("player"),"GameFontNormalLarge","CENTER")
    strip(page,8,43,281,33,.15,.105,.065)
    strip(page,297,43,510,33,.15,.105,.065)
    strip(page,292,43,1,337,.54,.37,.15)
    local jobs=label(16,52,263,"","GameFontNormal")
    label(331,52,175,T("Materials"),"GameFontNormal")
    local headers={T("Need"),T("Bags"),T("Ordered"),T("Missing")}
    for i,name in ipairs(headers) do label(510+(i-1)*73,53,68,name,nil,"RIGHT") end
    local emptyJobs=label(12,108,270,T("No work taken"),"GameFontHighlight","CENTER")
    local emptyMats=label(310,108,480,T("No materials required"),"GameFontHighlight","CENTER")
    local summary=label(12,390,790,"","GameFontHighlightSmall")
    local status=label(12,454,582,"","GameFontHighlightSmall")
    strip(page,9,439,797,1,.54,.37,.15)
    local include=CreateFrame("CheckButton",nil,page,"UICheckButtonTemplate")
    include:SetPoint("TOPLEFT",9,-408)
    include:SetSize(26,26)
    include:SetChecked(true)
    label(39,415,270,T("Include negotiable materials"),"GameFontHighlight")
    label(330,415,475,T("Ordered includes your active personal requests."),"GameFontHighlightSmall")
    local paint,submit,confirm,signature,seen,lastRevision,waiting
    local excluded={}
    local function list(x,width)
        local pane=CreateFrame("Frame",nil,page)
        pane:SetPoint("TOPLEFT",x,-78)
        pane:SetSize(width,270)
        pane:EnableMouseWheel(true)
        pane.rows,pane.offset={},0
        local function turn(n)
            pane.offset=math.max(0,pane.offset+n)
            paint()
        end
        pane:SetScript("OnMouseWheel",function(_,d) turn(-d) end)
        pane.prev=button(page,x,353,36,"<",function() turn(-7) end)
        pane.next=button(page,x+width-36,353,36,">",function() turn(7) end)
        pane.range=label(x+40,360,width-80,"","GameFontHighlightSmall","CENTER")
        for i=1,7 do
            local b=CreateFrame("Button",nil,pane)
            pane.rows[i]=b
            b:SetPoint("TOPLEFT",0,-(i-1)*39)
            b:SetSize(width,38)
            fill(b,.09,.06,.04,i%2==1 and .72 or .34)
            fill(b,.86,.55,.12,.22,0,"HIGHLIGHT")
        end
        function pane:render(rows)
            local count=#rows
            self.offset=math.max(0,math.min(self.offset,math.max(0,count-7)))
            for i,b in ipairs(self.rows) do
                local n=self.offset+i
                b.row=rows[n]
                if b.row then b:Show() b:paint(n) else b:Hide() end
            end
            self.range:SetText(count>0 and (self.offset+1).."–"..math.min(self.offset+7,count).." / "..count or "")
            self.prev:SetEnabled(self.offset>0)
            self.next:SetEnabled(self.offset+7<count)
        end
        return pane
    end
    local function hover(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        GameTooltip:SetText(loc.display(b.row))
        if b.row.reason then GameTooltip:AddLine(b.row.reason,1,.68,.35,true) end
        GameTooltip:Show()
    end
    local function leave(b)
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    end
    local left,right=list(8,281),list(297,510)
    for _,pane in ipairs({left,right}) do
        for _,b in ipairs(pane.rows) do
            b:SetScript("OnEnter",hover)
            b:SetScript("OnLeave",leave)
            b:SetScript("OnHide",leave)
        end
    end
    for _,b in ipairs(left.rows) do
        b.icon=inventorySlot(b,5,5,28)
        b.title=textAt(b,"GameFontNormalSmall",41,4,188)
        b.qty=textAt(b,"GameFontHighlightSmall",228,4,48,"RIGHT")
        b.owner=textAt(b,"GameFontHighlightSmall",41,21,123)
        b.state=textAt(b,"GameFontHighlightSmall",164,21,112,"RIGHT")
        function b:paint(i)
            self.icon:SetTexture(orderIcon(self.row))
            self.title:SetText(loc.display(self.row))
            self.qty:SetText("×"..self.row.qty)
            self.owner:SetText(self.row.customer)
            self.state:SetText(page.work.labels[i])
        end
        b:SetScript("OnClick",function(self)
            if not net.valid(self.row) then paint() return end
            page:Hide()
            w.highlightTab("Orders")
            open(self.row)
        end)
    end
    for _,b in ipairs(right.rows) do
        b.check=CreateFrame("CheckButton",nil,b,"UICheckButtonTemplate")
        b.check:SetSize(24,24)
        b.check:SetPoint("TOPLEFT",2,-7)
        b.icon=inventorySlot(b,32,6,26)
        b.title=textAt(b,"GameFontHighlightSmall",65,12,145)
        b.values={}
        for i=1,4 do b.values[i]=textAt(b,"GameFontHighlightSmall",213+(i-1)*73,12,68,"RIGHT") end
        function b:paint()
            local r=self.row
            self.icon:SetTexture(r.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            self.title:SetText(loc.display(r))
            self.check:SetEnabled(not not r.canOrder)
            self.check:SetChecked(r.canOrder and not excluded[r.id] or false)
            self.values[1]:SetText(r.need)
            self.values[2]:SetText(r.bag or "?")
            self.values[3]:SetText(r.incoming)
            self.values[4]:SetText((r.missing==0 and "|cff85ee88" or "|cffff8866")..(r.missing or "?").."|r")
        end
        local function toggle()
            local r=b.row
            if not r or not r.canOrder then return end
            excluded[r.id]=not excluded[r.id]
            confirm=nil
            paint()
        end
        b.check:SetScript("OnClick",toggle)
        b:SetScript("OnClick",toggle)
    end
    local function selection(work)
        local rows,keys={},{}
        for _,r in ipairs(work.materials) do
            if r.canOrder and not excluded[r.id] then
                rows[#rows+1]=r
                keys[#keys+1]=r.id.."="..r.missing
            end
        end
        return rows,table.concat(keys,",")
    end
    paint=function(message)
        page.dirty=nil
        local work=book.workload(data,include:GetChecked())
        page.work=work
        seen,lastRevision,waiting=book.change,revision+loc.translations,work.waiting>0
        local rows,key=selection(work)
        if key~=signature then confirm=nil end
        signature=key
        jobs:SetText(T("In Progress").." ("..(#work.items-work.ready)..")    "..T("Ready").." ("..work.ready..")")
        left:render(work.items)
        right:render(work.materials)
        if #work.items==0 then emptyJobs:Show() else emptyJobs:Hide() end
        if #work.materials==0 then emptyMats:SetText(work.unknown>0 and T("Scan the missing recipes to calculate materials.") or T("No materials required")) emptyMats:Show()
        else emptyMats:Hide() end
        summary:SetText(T("Your share only   •   Excluded: %d ready, %d pending, %d incomplete recipes"):format(work.ready,work.waiting,work.unknown))
        status:SetText(message or (confirm and T("Confirm personal orders with partial fulfillment and no reward.") or
            work.blocked>0 and (work.blocked.." unavailable. Hover over a material for details.") or
            T("Select missing materials. Compatible Open orders will merge.")))
        submit:SetEnabled(#rows>0)
        submit:SetText((confirm and T("Confirm") or T("Order Missing")).." ("..#rows..")")
    end
    submit=button(page,609,447,195,T("Order Missing"),function()
        local rows,key=selection(book.workload(data,include:GetChecked()))
        if key~=signature or #rows==0 then paint("Requirements changed. Review the new quantities.") return end
        if not confirm then confirm=true paint() return end
        confirm=nil
        if not net.canPostBatch(data,#rows) then paint(T("Sync busy or guild changed. Try again shortly.")) return end
        for i,r in ipairs(rows) do
            local placed,_,reason=book.place(data,{item=r.name,itemID=r.id,icon=r.icon,qty=r.missing,customer=UnitName("player"),
                reward=0,partial=true,note=""},true)
            if not placed then refresh() paint(T("Published %d. Drafts left: %d. %s"):format(i-1,#rows-i+1,reason)) return end
        end
        refresh()
        paint("Requested "..#rows.." material types.")
    end)
    include:SetScript("OnClick",function() confirm=nil paint() end)
    page:Hide()
    page:SetScript("OnShow",function() confirm=nil paint() end)
    local nextUpdate=0
    page:SetScript("OnUpdate",function()
        local t=GetTime()
        if t<nextUpdate then return end
        nextUpdate=t+.5
        if page.dirty or seen~=book.change or lastRevision~=revision+loc.translations or waiting then
            paint()
        end
    end)
    return page
end

-- Drafts contain scalar fields only. Each saved template owns its own rows.
local function copyDrafts(rows)
    local out={}
    for i,row in ipairs(rows) do
        out[i]={}
        for k,v in pairs(row) do out[i][k]=v end
    end
    return out
end

function book.basketWindow(w,data,open,refresh)
    local store=book.basket(data)
    local page=CreateFrame("Frame",nil,w)
    page:SetPoint("TOPLEFT",16,-54)
    page:SetSize(815,484)
    page:SetFrameLevel(w:GetFrameLevel()+12)
    page:EnableMouse(true)
    fill(page,.085,.062,.044,1)
    parchment(page,2,.22)
    local function label(x,y,width,title,font,align)
        local l=textAt(page,font or "GameFontNormal",x,y,width,align)
        l:SetText(title)
        return l
    end
    strip(page,8,9,217,32,.15,.105,.065)
    strip(page,236,9,570,32,.15,.105,.065)
    strip(page,230,9,1,414,.54,.37,.15)
    strip(page,8,430,798,1,.54,.37,.15)
    label(18,18,195,T("Templates"))
    local title=label(246,18,210,T("Basket"))
    local reward=label(450,18,346,"",nil,"RIGHT")
    local status=label(12,451,575,"","GameFontHighlightSmall")
    local empty=label(246,155,550,T("Use Add Item or Add to Basket in New Order."),"GameFontHighlight","CENTER")
    local noTemplates=label(13,89,205,T("No saved templates"),"GameFontHighlightSmall","CENTER")
    local name=CreateFrame("EditBox",nil,page,"InputBoxTemplate")
    page.templateName=name
    name:SetPoint("TOPLEFT",22,-309)
    name:SetSize(190,24)
    name:SetMaxLetters(32)
    name:SetAutoFocus(false)
    name:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    name:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    label(15,289,205,T("Template name"),"GameFontNormalSmall")
    local offset,start,selected,pending=0,0
    local lines,templates={},{}
    local publish,save,loadTemplate,remove,clear
    local function notice(s)
        status:SetText(s or (data==net.data and T("Drafts are private. Publish All shares these orders with your guild.") or
            T("Local mode. Publish All creates local orders only.")))
    end
    local function confirm(action,message)
        if pending==action then pending=nil return true end
        pending=action
        notice(message)
    end
    local function pager(x,y,width,change)
        local prev=button(page,x,y,32,"<",function() change(-1) end)
        local nextButton=button(page,x+width-32,y,32,">",function() change(1) end)
        local count=label(x+34,y+6,width-68,"","GameFontHighlightSmall","CENTER")
        return function(first,n,size)
            prev:SetEnabled(first>0)
            nextButton:SetEnabled(first+size<n)
            count:SetText(n>0 and ((first+1).."–"..math.min(n,first+size).." / "..n) or "")
        end
    end
    local templateRange=pager(13,251,207,function(d) start=start+6*d page:update() end)
    local itemRange=pager(245,391,199,function(d) offset=offset+6*d page:update() end)
    for i=1,6 do
        local t=CreateFrame("Button",nil,page)
        templates[i]=t
        t:SetSize(217,33)
        t:SetPoint("TOPLEFT",8,-43-(i-1)*34)
        fill(t,.09,.06,.04,.6)
        t.mark=fill(t,.86,.55,.12,.32,0,"BORDER")
        fill(t,.86,.55,.12,.18,0,"HIGHLIGHT")
        t.title=textAt(t,"GameFontHighlightSmall",7,10,201)
        t:SetScript("OnClick",function()
            selected=t.key
            name:SetText(selected)
            name:ClearFocus()
            page:update()
        end)
        t:EnableMouseWheel(true)
        t:SetScript("OnMouseWheel",function(_,d) start=start-d page:update() end)
        local line=CreateFrame("Frame",nil,page)
        lines[i]=line
        line:SetSize(570,55)
        line:SetPoint("TOPLEFT",236,-43-(i-1)*57)
        fill(line,.09,.06,.04,i%2==1 and .72 or .34)
        line.icon=inventorySlot(line,8,10,34)
        line.title=textAt(line,"GameFontNormal",52,10,227)
        line.info=textAt(line,"GameFontHighlightSmall",52,31,362)
        line.reward=textAt(line,"GameFontHighlightSmall",277,11,139,"RIGHT")
        line.edit=button(line,425,15,61,T("Edit"),function()
            name:ClearFocus()
            pending=nil
            open(store.rows[line.index],"basket",line.index)
        end)
        line.remove=button(line,488,15,78,T("Remove"),function()
            table.remove(store.rows,line.index)
            page:update()
        end)
        line:EnableMouseWheel(true)
        line:SetScript("OnMouseWheel",function(_,d) offset=offset-d page:update() end)
    end
    save=button(page,12,342,209,T("Save Template"),function()
        local key=(name:GetText() or ""):match("^%s*(.-)%s*$")
        if key=="" or key:find("[|%c]") then notice(T("Enter a plain template name.")) return end
        if #store.rows==0 then return end
        if store.templates[key] and not confirm("save"..key,T("Click Save Template again to replace the saved list.")) then return end
        store.templates[key]=copyDrafts(store.rows)
        selected=key
        name:ClearFocus()
        page:update(nil,true)
        notice(T("Saved template:").." "..key)
    end)
    loadTemplate=button(page,12,378,101,T("Load"),function()
        if not selected then return end
        if #store.rows>0 and not confirm("load",T("Click Load again to replace the current basket.")) then return end
        store.rows=copyDrafts(store.templates[selected])
        page:update(1)
    end)
    remove=button(page,119,378,102,T("Delete"),function()
        if not selected or not confirm("delete",T("Click Delete again to remove the selected template.")) then return end
        store.templates[selected]=nil
        selected=nil
        name:SetText("")
        page:update()
    end)
    button(page,470,391,155,"+ Add Item",function()
        name:ClearFocus()
        pending=nil
        open(nil,"basket",0)
    end)
    clear=button(page,635,391,163,T("Clear Basket"),function()
        if not confirm("clear",T("Click Clear Basket again to remove all draft items.")) then return end
        store.rows={}
        page:update()
    end)
    -- B6 has 150 queue slots for order events and their verification packets.
    local function batchSize(n)
        return data==net.data and math.min(n,75) or n
    end
    publish=button(page,603,443,196,T("Publish All"),function()
        local rows=store.rows
        if #rows==0 then return end
        local count=batchSize(#rows)
        if not net.canPostBatch(data,count) then
            notice(T("Sync busy or guild changed. Try again shortly."))
            return
        end
        -- Validate the whole list before committing the first row.
        for i,r in ipairs(rows) do
            if r.guild and (not officerAccess() or r.guildName~=GetGuildInfo("player")) then
                page:update(i)
                notice("Item "..i.." requires officer access in the original guild.")
                return
            end
            if r.itemID then
                local _,_,_,allowed=itemDetails(r.itemID)
                if allowed==false or (allowed==nil and not readItem(r.itemID)) then
                    page:update(i)
                    notice("Item "..i.." is unavailable. Check its item data before publishing.")
                    return
                end
            end
        end
        -- Commit a prefix. Keep the first rejected row and the untouched suffix.
        for i=1,count do
            local draft={}
            for k,v in pairs(rows[1]) do draft[k]=v end
            draft.customer=UnitName("player")
            local placed,_,reason=book.place(data,draft,draft.merge)
            if not placed then
                refresh()
                page:update(1)
                notice(T("Published %d. Drafts left: %d. %s"):format(i-1,#rows,reason))
                return
            end
            table.remove(rows,1)
        end
        refresh()
        page:update(1)
        notice(T("Published").." "..count.." basket entries. Remaining drafts: "..#rows..".")
    end)
    function page:update(index,focusTemplate)
        pending=nil
        notice()
        local keys={}
        for key in pairs(store.templates) do keys[#keys+1]=key end
        table.sort(keys)
        if focusTemplate then
            for i,k in ipairs(keys) do if k==selected then start=i-1 break end end
        end
        start=math.max(0,math.min(start,#keys-6))
        templateRange(start,#keys,6)
        if #keys==0 then noTemplates:Show() else noTemplates:Hide() end
        for i,t in ipairs(templates) do
            t.key=keys[start+i]
            if t.key then
                t.title:SetText(t.key.." ("..#store.templates[t.key]..")")
                if t.key==selected then t.mark:Show() else t.mark:Hide() end
                t:Show()
            else t:Hide() end
        end
        loadTemplate:SetEnabled(selected~=nil)
        remove:SetEnabled(selected~=nil)
        local n,total=#store.rows,0
        for _,r in ipairs(store.rows) do total=total+r.reward end
        title:SetText(T("Basket").." ("..n..")")
        reward:SetText(T("Total reward").."   "..money(total))
        if index then offset=math.floor((index-1)/6)*6 end
        offset=math.max(0,math.min(offset,n-6))
        itemRange(offset,n,6)
        if n==0 then empty:Show() else empty:Hide() end
        for i,line in ipairs(lines) do
            line.index=offset+i
            local r=store.rows[line.index]
            if r then
                line.icon:SetTexture(orderIcon(r))
                line.title:SetText("×"..r.qty.."  "..loc.display(r))
                line.info:SetText((r.guild and "|cffffd100"..T("Guild").."|r" or T("Personal"))..
                    (r.partial and "  •  "..T("Partial") or "  •  Full only")..(r.merge and "  •  Merge" or "  •  Separate")..
                    (r.supply and ("  •  "..T(r.supply:match("^Materials (%a+)"))) or "")..(r.note~="" and "  •  "..T("Note") or ""))
                line.reward:SetText(r.reward>0 and money(r.reward) or "—")
                line:Show()
            else line:Hide() end
        end
        clear:SetEnabled(n>0)
        save:SetEnabled(n>0)
        publish:SetText(n>batchSize(n) and (T("Publish first").." "..batchSize(n)) or T("Publish All"))
        publish:SetEnabled(n>0)
    end
    page:Hide()
    page:SetScript("OnShow",function() page:update() end)
    page:SetScript("OnHide",function() name:ClearFocus() end)
    return page
end

function book.historyWindow(w,data,open)
    local page=CreateFrame("Frame",nil,w)
    page:SetPoint("TOPLEFT",16,-54)
    page:SetSize(815,484)
    page:SetFrameLevel(w:GetFrameLevel()+12)
    page:EnableMouse(true)
    fill(page,.085,.062,.044,1)
    parchment(page,2,.22)
    local function label(x,y,width,s,font,align)
        local l=textAt(page,font or "GameFontNormal",x,y,width,align)
        l:SetText(s)
        return l
    end
    local function when(t)
        return date and date("%Y-%m-%d  %H:%M",t) or tostring(t)
    end
    local function outcome(r)
        if r.done==0 then return "|cffff9566"..T("Canceled").."|r" end
        if r.cancel>0 then return "|cffffcc55"..T("Partial").."|r" end
        return "|cff55e78c"..T("Completed").."|r"
    end
    label(14,15,90,T("History"),"GameFontNormalLarge")
    local search=CreateFrame("EditBox",nil,page,"InputBoxTemplate")
    page.search=search
    search:SetPoint("TOPLEFT",177,-10)
    search:SetSize(209,24)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    label(110,16,62,T("Search"))
    strip(page,8,46,440,30,.15,.105,.065)
    strip(page,455,46,1,426,.54,.37,.15)
    strip(page,463,46,344,30,.15,.105,.065)
    local count=label(18,54,328,"")
    label(338,54,100,T("Status"),nil,"RIGHT")
    local title=label(475,54,320,T("Order details"))
    local detail=label(475,88,320,"","GameFontHighlight")
    detail:SetWordWrap(true)
    local note=label(475,311,320,"","GameFontHighlightSmall")
    note:SetWordWrap(true)
    note:SetHeight(92)
    note:SetJustifyV("TOP")
    local hint=label(475,286,310,"")
    local rowButtons={}
    local all,list,selected,start,section={}, {},nil,1,1
    local scopes={T("All Orders"),T("My Orders"),T("My Work"),T("Guild Orders")}
    local states={T("All Statuses"),T("Completed"),T("Canceled"),T("Partial")}
    local days={30,7,90,0}
    local scope,state,period=1,1,1
    local prev,nextBtn,repeatBtn,up,down
    local function render()
        local n=#list
        count:SetText(page.loading and T("Reading history...") or n==0 and T("No matching orders") or
            string.format(T("Orders").."   %d–%d / %d",start,math.min(start+7,n),n))
        prev:SetEnabled(start>1)
        nextBtn:SetEnabled(start+8<=n)
        for i,b in ipairs(rowButtons) do
            local r=list[start+i-1]
            b.entry=r
            if r then
                b.icon:SetTexture(orderIcon(r))
                b.title:SetText(loc.display(r).."  ×"..(r.done+r.cancel))
                b.sub:SetText(r.customer.."   •   "..when(r.finished))
                b.status:SetText(outcome(r))
                b.bg:SetColorTexture(.55,.36,.1,r==selected and .55 or i%2==1 and .12 or 0)
                b:Show()
            else b:Hide() end
        end
        local r=selected
        repeatBtn:SetEnabled(r~=nil and r.done+r.cancel<=9999 and r.reward<=maxReward)
        up:Hide() down:Hide()
        if not r then
            title:SetText(T("Order details")) detail:SetText("") note:SetText("") hint:SetText("")
            return
        end
        title:SetText(loc.display(r))
        detail:SetText(table.concat({
            (r.guild and T("Guild Order") or T("Personal Order")).."   •   "..outcome(r),
            T("Customer").."    "..r.customer,
            T("Posted").."    "..when(r.posted),
            T("Closed").."    "..when(r.finished),
            T("Duration").."    "..duration(math.max(0,r.finished-r.posted)),
            T("Completed").."    "..r.done.."     "..T("Canceled").."    "..r.cancel,
            T("Total reward").."    "..(r.reward>0 and money(r.reward) or T("Not specified"))
        },"\n\n"))
        local people={}
        for name,q in pairs(r.workers) do people[#people+1]=name.."   ×"..q end
        table.sort(people)
        local workers=math.max(1,math.ceil(#people/5))
        local pages=workers+(r.notes and #r.notes or 0)
        section=math.max(1,math.min(section,pages))
        if section<=workers then
            hint:SetText(T("Craftsmen")..(r.compact and "   •   "..T("Summary") or ""))
            note:SetText(#people>0 and table.concat(people,"\n",(section-1)*5+1,math.min(section*5,#people)) or T("No recorded crafter"))
        else
            hint:SetText(T("Comment").." "..(section-workers).." / "..#r.notes)
            note:SetText(r.notes[section-workers].text)
        end
        if pages>1 then
            up:Show() down:Show()
            up:SetEnabled(section>1) down:SetEnabled(section<pages)
        end
    end
    local function turn(delta)
        if start+delta<1 or start+delta>#list then return end
        start=start+delta
        selected,section=list[start],1
        render()
    end
    local function filter()
        local q=searchLower(search:GetText() or "")
        local cutoff=days[period]>0 and now()-days[period]*86400 or 0
        list={}
        for _,r in ipairs(all) do
            if r.finished>=cutoff and (scope==1 or scope==2 and r.mine or scope==3 and r.work or scope==4 and r.guild)
                and (state==1 or state==2 and r.done>0 or state==3 and r.cancel>0 or state==4 and r.done>0 and r.cancel>0)
                and r.search:find(q,1,true) then list[#list+1]=r end
        end
        start,section,selected=1,1,list[1]
        render()
    end
    local byScope=button(page,399,10,142,scopes[1],function(b)
        scope=scope%#scopes+1 b:SetText(scopes[scope]) filter()
    end)
    local byState=button(page,546,10,137,states[1],function(b)
        state=state%#states+1 b:SetText(states[state]) filter()
    end)
    local byPeriod=button(page,688,10,116,days[period].." "..T("days"),function(b)
        period=period%#days+1
        b:SetText(days[period]==0 and T("All time") or days[period].." "..T("days")) filter()
    end)
    for i=1,8 do
        local b=CreateFrame("Button",nil,page)
        rowButtons[i]=b
        b:SetSize(440,43)
        b:SetPoint("TOPLEFT",8,-77-(i-1)*44)
        b.bg=fill(b,.4,.25,.1,.15)
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetSize(34,34) b.icon:SetPoint("LEFT",5,0)
        b.title=textAt(b,"GameFontNormal",48,5,281)
        b.sub=textAt(b,"GameFontHighlightSmall",48,24,375)
        b.status=textAt(b,"GameFontNormalSmall",331,7,99,"RIGHT")
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        b:SetScript("OnClick",function(self) selected,section=self.entry,1 render() end)
    end
    prev=button(page,16,442,126,T("Previous"),function() turn(-8) end)
    nextBtn=button(page,314,442,126,T("Next"),function() turn(8) end)
    button(page,155,442,146,T("Reset Filters"),function()
        scope,state,period=1,1,1
        byScope:SetText(scopes[1]) byState:SetText(states[1]) byPeriod:SetText(days[period].." "..T("days"))
        search:SetText("") search:ClearFocus() filter()
    end)
    up=button(page,716,280,36,"<",function() section=section-1 render() end)
    down=button(page,758,280,36,">",function() section=section+1 render() end)
    repeatBtn=button(page,552,442,165,T("Repeat Order"),function()
        local r=selected
        if not r or r.done+r.cancel>9999 or r.reward>maxReward then return end
        page:Hide() w.highlightTab("Orders")
        open({item=r.item,itemID=r.itemID,spellID=r.spellID,icon=r.icon,
            qty=r.done+r.cancel,reward=r.reward},"copy")
    end)
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel",function(_,v) turn(v>0 and -8 or 8) end)
    search:SetScript("OnTextChanged",filter)
    search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    local roots,read,index
    page:Hide()
    page:SetScript("OnShow",function()
        roots,read=net.historySource(data)
        index,page.loading=1,true
        filter()
    end)
    page:SetScript("OnUpdate",function()
        if not page.loading then return end
        for i=index,math.min(index+24,#roots) do
            local r=read(roots[i])
            if r then
                local names={r.item,loc.display(r),r.customer}
                for name in pairs(r.workers) do names[#names+1]=name end
                r.search=searchLower(table.concat(names," "))
                all[#all+1]=r
            end
        end
        index=index+25
        if index>#roots then
            page.loading=false
            roots,read=nil,nil
            table.sort(all,function(a,b)
                if a.finished==b.finished then return a.root<b.root end
                return a.finished>b.finished
            end)
            filter()
        end
    end)
    page:SetScript("OnHide",function()
        search:ClearFocus()
        roots,read,all,list,selected,page.loading=nil,nil,{},{},nil,false
        for _,b in ipairs(rowButtons) do b.entry=nil end
    end)
    return page
end

function alerts.settings(w)
    local page=CreateFrame("Frame",nil,w)
    page:SetPoint("TOPLEFT",16,-54)
    page:SetSize(815,484)
    page:SetFrameLevel(w:GetFrameLevel()+12)
    page:EnableMouse(true)
    fill(page,.085,.062,.044,1)
    parchment(page,2,.20)
    local p=alerts.options()
    local checks,modes,skills={},{},{}
    local paint,seen
    local offset=0
    local function heading(x,y,title)
        strip(page,x,y,383,32,.15,.105,.065)
        strip(page,x,y+31,383,1,.54,.37,.15)
        textAt(page,"GameFontNormal",x+10,y+9,360):SetText(title)
    end
    local function check(x,y,label,click)
        local c=CreateFrame("CheckButton",nil,page,"UICheckButtonTemplate")
        c:SetPoint("TOPLEFT",x,-y)
        c:SetSize(26,26)
        c.caption=textAt(c,"GameFontHighlight",30,6,340)
        c.caption:SetText(label)
        c:SetScript("OnClick",click)
        return c
    end
    local function option(x,y,key,label)
        checks[key]=check(x,y,label,function(c)
            p[key]=not not c:GetChecked()
            if key=="anonymous" then book.visibility(true) end
            if key=="glow" and not p.glow then alerts.clear() end
            if key=="banner" and not p.banner then
                if alerts.frame then alerts.frame:Hide() end
                alerts.active=nil
                for _,a in ipairs(alerts.pending) do a.banner=false end
            end
            paint()
        end)
    end
    textAt(page,"GameFontNormalLarge",10,12,795,"CENTER"):SetText(T("Settings").."  •  "..UnitName("player"))
    option(20,6,"anonymous",T("Anonymous crafter"))
    checks.anonymous.caption:SetWidth(228)
    checks.anonymous:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(T("Anonymous crafter"))
        GameTooltip:AddLine(T("Guild recipes still count. Your name and skill are hidden in the directory."),1,.87,.5,true)
        GameTooltip:AddLine(T("Orders and network identifiers remain visible."),1,1,1,true)
        GameTooltip:Show()
    end)
    checks.anonymous:SetScript("OnLeave",function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    strip(page,407,46,1,374,.43,.29,.13)
    heading(13,44,T("New work"))
    for i,s in ipairs({{"off",T("Disabled")},{"matching",T("Matching Orders")},{"professions",T("My Professions")}}) do
        local key=s[1]
        modes[key]=check(20,84+32*(i-1),s[2],function() p.mode=key paint() end)
    end
    local hint=textAt(page,"GameFontHighlightSmall",23,183,365)
    option(20,208,"extra",T("Include additional quantities"))
    option(20,240,"known",T("Known recipes only"))
    heading(13,278,T("Scanned professions"))
    local empty=textAt(page,"GameFontHighlightSmall",23,327,365)
    empty:SetText(T("Open a profession to scan your recipes."))
    for i=1,6 do
        local c=check(20+188*((i-1)%2),318+31*math.floor((i-1)/2),"",function(self)
            if self:GetChecked() then p.excluded[self.trade]=nil else p.excluded[self.trade]=true end
        end)
        c.caption:SetWidth(155)
        skills[i]=c
    end
    local prev=button(page,312,282,34,"<",function() offset=offset-6 paint() end)
    local nextPage=button(page,351,282,34,">",function() offset=offset+6 paint() end)
    heading(419,44,T("My orders"))
    option(426,84,"TAKE",T("A crafter takes my order"))
    option(426,116,"RELEASE",T("A crafter releases my order"))
    option(426,148,"READY",T("My order is ready"))
    heading(419,184,T("Delivery"))
    option(426,222,"banner",T("Achievement-style banner"))
    option(426,254,"chat",T("Chat message"))
    option(426,286,"sound",T("Sound effect"))
    option(426,318,"glow",T("Highlight the minimap button"))
    textAt(page,"GameFontHighlightSmall",428,349,365):SetText(T("Open Orders to clear the highlight."))
    textAt(page,"GameFontHighlightSmall",428,366,365):SetText(T("Alerts wait until combat ends."))
    local choices={"auto","enUS","ukUA","ruRU"}
    local labels={auto=T("Automatic"),enUS="English",ukUA="Українська",ruRU="Русский"}
    local choice=1
    for i,key in ipairs(choices) do if db.language==key then choice=i end end
    textAt(page,"GameFontNormal",428,395,84):SetText(T("Language"))
    local notice=textAt(page,"GameFontHighlightSmall",653,396,148,"RIGHT")
    local function languageHint()
        notice:SetText((db.language or "auto")== (loc.preference or "auto") and labels[loc.mode] or T("Apply with /reload"))
    end
    languageHint()
    button(page,505,389,143,labels[choices[choice]],function(self)
        choice=choice%#choices+1
        db.language=choices[choice]
        self:SetText(labels[db.language])
        languageHint()
    end)
    strip(page,13,426,789,1,.54,.37,.15)
    local status=textAt(page,"GameFontHighlightSmall",22,448,318)
    button(page,636,440,155,T("Test Notification"),function()
        alerts.send(p,nil,{item="Healing Potion",itemID=929})
    end)
    paint=function()
        seen=book.change
        for k,c in pairs(modes) do c:SetChecked(k==p.mode) end
        for k,c in pairs(checks) do c:SetChecked(p[k]) end
        checks.extra:SetEnabled(p.mode~="off")
        checks.known:SetEnabled(p.mode=="professions")
        hint:SetText(p.mode=="matching" and T("Items and enchants you have in progress.") or
            p.mode=="professions" and T("Products of the professions selected below.") or
            T("Your own order updates are controlled separately."))
        local names={}
        for label in pairs(alerts.professions()) do names[#names+1]=label end
        table.sort(names)
        offset=math.max(0,math.min(offset,6*math.floor((#names-1)/6)))
        if #names==0 then empty:Show() else empty:Hide() end
        if #names>6 then prev:Show() nextPage:Show() else prev:Hide() nextPage:Hide() end
        prev:SetEnabled(offset>0)
        nextPage:SetEnabled(offset+6<#names)
        for i,c in ipairs(skills) do
            c.trade=names[offset+i]
            if c.trade then
                c.caption:SetText(T(c.trade))
                c:SetChecked(not p.excluded[c.trade])
                c:SetEnabled(p.mode=="professions")
                c:Show()
            else c:Hide() end
        end
        status:SetText((p.chat or p.sound or p.glow) and T("Changes are saved automatically for this character.") or
            T("All delivery methods are disabled."))
    end
    page:SetScript("OnShow",paint)
    page:SetScript("OnUpdate",function() if seen~=book.change then paint() end end)
    paint()
    return page
end

local tabWidth=46
local function sideTabs(w,navigate)
    local tabs={}
    local function highlightTab(label)
        w.section:SetText(T(label))
        for name,tab in pairs(tabs) do
            local active=name==label
            tab.icon:SetAlpha(active and 1 or .72)
            if active then tab.gold:Show() else tab.gold:Hide() end
        end
    end
    for i,spec in ipairs({
        {"Orders","INV_Misc_Note_01"},
        {"Catalog","INV_Misc_Book_09"},
        {"Craftsmen","Trade_BlackSmithing"},
        {"Workshop","INV_Hammer_20"},
        {"Basket","INV_Misc_Bag_10"},
        {"History","INV_Misc_Book_11"},
        {"Settings","INV_Misc_Gear_01"},
    }) do
        local label=spec[1]
        local tab=CreateFrame("Button",nil,w)
        tabs[label]=tab
        tab:SetSize(40,40)
        tab:SetPoint("TOPLEFT",w,"TOPRIGHT",0,-66-(i-1)*52)
        local rim=tab:CreateTexture(nil,"BACKGROUND")
        rim:SetSize(80,80)
        rim:SetPoint("TOPLEFT",-4,14)
        rim:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
        tab.gold=fill(tab,1,.77,.13,1,-2,"BORDER")
        tab.icon=tab:CreateTexture(nil,"ARTWORK")
        tab.icon:SetAllPoints(tab)
        tab.icon:SetTexture("Interface\\Icons\\"..spec[2])
        tab.icon:SetTexCoord(.045,.955,.045,.955)
        local hover=tab:CreateTexture(nil,"HIGHLIGHT")
        hover:SetAllPoints(tab)
        hover:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
        hover:SetBlendMode("ADD")
        tab:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_LEFT")
            GameTooltip:AddLine(T(label))
            GameTooltip:Show()
        end)
        local function leave()
            if GameTooltip:IsOwned(tab) then GameTooltip:Hide() end
        end
        tab:SetScript("OnLeave",leave)
        tab:SetScript("OnHide",leave)
        tab:SetScript("OnClick",function() leave() navigate(label,highlightTab) end)
    end
    highlightTab("Orders")
    w.highlightTab=highlightTab
    return tabs
end

-- Built-in client art only. Create each region once, outside the repaint path.
function book.chrome(parent,layer,file,x,y,width,height)
    local art=parent:CreateTexture(nil,layer)
    art:SetPoint("TOPLEFT",x,-y)
    art:SetSize(width,height)
    art:SetTexture("Interface\\"..file)
    return art
end
local boardNumber=0
local function createBoard()
    local data = net.data or localOrders()
    if not data then say("Character not ready. Try again in a moment.") return end
    local open,mask,updateTiming,request,quantityMask
    local prefs = type(db.preview)=="table" and db.preview or {}
    db.preview = prefs
    if prefs.localMode==nil then prefs.hidden,prefs.localMode=true,true end
    local rows = samples(now())
    boardNumber=boardNumber+1
    local frameName="CraftsmensTerraceBoard"..(boardNumber==1 and "" or boardNumber)
    local w = CreateFrame("Frame",frameName,UIParent,
        BackdropTemplateMixin and "BackdropTemplate" or nil)
    local width=28+#B.columns*273
    w:SetSize(width,554)
    local function fit()
        w:SetScale(math.min(1,(UIParent:GetWidth()-24)/(width+tabWidth),(UIParent:GetHeight()-24)/554))
    end
    fit()
    w:SetPoint("CENTER",UIParent,"CENTER",tonumber(prefs.x) or 0,tonumber(prefs.y) or 0)
    w:SetFrameStrata("DIALOG")
    w:EnableMouse(true)
    w:SetMovable(true)
    w:SetClampRectInsets(0,tabWidth,0,0)
    w:SetClampedToScreen(true)
    fill(w,.055,.043,.033,1,6)
    if w.SetBackdrop then
        w:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile="Interface\\DialogFrame\\UI-DialogBox-Gold-Border",edgeSize=28,
            tile=true,tileSize=32,insets={left=7,right=7,top=7,bottom=7}})
    end
    parchment(w,12,.18)
    book.chrome(w,"ARTWORK","PaperDollInfoFrame\\UI-GearManager-Title-Background",13,12,width-26,37)
    strip(w,16,50,width-32,1,.61,.44,.21,"ARTWORK")
    strip(w,16,499,width-32,1,.61,.44,.21,"ARTWORK")
    table.insert(UISpecialFrames,frameName)
    local title = CreateFrame("Frame",nil,w)
    title:SetPoint("TOPLEFT",14,-12)
    title:SetSize(width-65,40)
    title:EnableMouse(true)
    title:RegisterForDrag("LeftButton")
    title:SetScript("OnDragStart",function() w:StartMoving() end)
    title:SetScript("OnDragStop",function()
        w:StopMovingOrSizing()
        local x,y = w:GetCenter()
        local px,py = UIParent:GetCenter()
        prefs.x,prefs.y = x-px/w:GetScale(),y-py/w:GetScale()
    end)
    local portrait=inventorySlot(title,9,4,30)
    portrait:SetTexture(emblem)
    w.section=textAt(title,"GameFontNormal",49,12,180)
    book.chrome(title,"ARTWORK","DialogFrame\\UI-DialogBox-Header",width/2-204,-6,380,72)
    textAt(title,"GameFontNormalLarge",width/2-132,10,236,"CENTER"):SetText(L.title)
    local network=CreateFrame("Frame",nil,w)
    w.connection=network
    network:SetSize(28,28)
    network:SetPoint("TOPLEFT",width-222,-506)
    network:EnableMouse(true)
    local light=book.chrome(network,"ARTWORK","FriendsFrame\\StatusIcon-Offline",4,4,20,20)
    local function statusTip()
        GameTooltip:SetText(net.data and T("Guild orders") or T("Local orders"))
        GameTooltip:AddLine(network.detail or networkStatus(),1,.84,.4)
        GameTooltip:Show()
    end
    network:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        statusTip()
    end)
    local function leaveStatus(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    network:SetScript("OnLeave",leaveStatus)
    network:SetScript("OnHide",leaveStatus)
    function network:update()
        local detail,state=networkStatus()
        state=state or "Offline"
        if state~=self.state then
            self.state=state
            light:SetTexture("Interface\\FriendsFrame\\StatusIcon-"..state)
        end
        if detail~=self.detail then
            self.detail=detail
            if GameTooltip:IsOwned(self) then statusTip() end
        end
    end
    textAt(title,"GameFontHighlightSmall",width-180,13,111,"RIGHT"):SetText(version)
    local close = CreateFrame("Button",nil,w,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-9,-9)
    close:SetScript("OnClick",function() w:Hide() end)

    local columns, cards, visible, totals = {}, {}, 6, {}
    local colors = {"ffd35c","71bcff","cba0ff"}
    local function highlight(root)
        for _,c in ipairs(cards) do
            local match=root and c.order and c.order.root==root
            if root and c.order and c.order.members then
                for _,part in ipairs(c.order.members) do
                    if part.root==root then match=true break end
                end
            end
            if match then c.glow:Show() else c.glow:Hide() end
        end
    end
    local dragging,refresh,hover
    local function paintTooltip(card,stamp)
        if dragging then return end
        local o = card.order
        if not o then return end
        GameTooltip:SetText(loc.display(o).."  ×"..o.qty)
        if net.priority(o) then GameTooltip:AddLine(T("Guild Order"),.85,.55,1)
        elseif o.guild then GameTooltip:AddLine(T("Guild priority not confirmed"),1,.7,.3) end
        if o.members then
            GameTooltip:AddLine(T(o.expanded and "Click to collapse this group." or "Click to expand this group."))
            if (o.reward or 0)>0 then GameTooltip:AddDoubleLine(T("Total reward"),money(o.reward)) end
            for i=1,math.min(8,#o.members) do
                local member=o.members[i]
                GameTooltip:AddDoubleLine(member.customer.."  #"..displayID(member.id),tostring(member.qty))
            end
            if #o.members>8 then GameTooltip:AddLine("+"..(#o.members-8).." "..T("more")) end
            GameTooltip:Show()
            return
        end
        GameTooltip:AddLine("#"..displayID(o.id).."  ·  "..B.columns[o.stage],1,1,1)
        if o.spellID then GameTooltip:AddDoubleLine(T("Direct enchant"),"Spell #"..o.spellID) end
        if o.sample then GameTooltip:AddLine(T("Sample • resets on reload")) end
        local trust=net.trust(o)
        if trust=="Your order" then
            GameTooltip:AddLine(T(trust),.55,.82,1)
        elseif trust then
            GameTooltip:AddDoubleLine(T("Order history"),T(trust))
            if trust=="Version mismatch" then
                GameTooltip:AddLine("Customer v"..net.mismatch(o).." cannot exchange B6 orders.",1,.6,.15,true)
            elseif trust=="Witnessed" then
                GameTooltip:AddLine(T("Seen directly this session. The balance may have changed."),1,.85,.35,true)
            end
            GameTooltip:AddLine(net.lastCheck(o),1,.82,.4)
        end
        if net.pending(o) then GameTooltip:AddLine(T("Pending: wait before crafting."),1,.6,.15) end
        if net.data and not o.sample and o.stage>=2 then
            GameTooltip:AddLine(T("Concurrent claims can change this quantity after sync."),1,.78,.2,true)
        end
        local comments=commentsFor(data,o)
        if comments then
            for i=1,math.min(3,#comments) do
                local entry=comments[i]
                GameTooltip:AddLine("×"..entry.qty.."  "..entry.text:gsub("\n"," "),1,.9,.65,true)
            end
            if #comments>3 then GameTooltip:AddLine("+"..(#comments-3).." more in details") end
        end
        if o.root~=o.id then GameTooltip:AddLine(B.part.." #"..displayID(o.root)) end
        GameTooltip:AddDoubleLine(B.customer,o.customer)
        if o.supply then GameTooltip:AddDoubleLine(T("Materials"),T(o.supply:match("^Materials (%a+)"))) end
        if (o.reward or 0)>0 then GameTooltip:AddDoubleLine(T("Reward"),money(o.reward)) end
        if o.crafter then GameTooltip:AddDoubleLine(B.crafter,o.crafter) end
        if o.parts then
            GameTooltip:AddLine(T("Parts • oldest first"))
            for i=1,math.min(#o.parts,8) do
                local part=o.parts[i]
                GameTooltip:AddDoubleLine("#"..displayID(part.id).."  ×"..part.qty,duration(phaseTime(part,part.stage,stamp)))
            end
            if #o.parts>8 then GameTooltip:AddLine("+"..(#o.parts-8).." "..T("more")) end
        end
        GameTooltip:AddDoubleLine(o.finished and B.duration or B.elapsed,duration((o.finished or stamp)-o.posted))
        for i=1,o.stage do
            GameTooltip:AddDoubleLine(B.columns[i],duration(phaseTime(o,i,stamp)))
        end
        local t=totals[o.root]
        GameTooltip:AddDoubleLine(T("Total requested").."  #"..displayID(o.root),tostring(t.total))
        for i,label in ipairs(B.columns) do GameTooltip:AddDoubleLine(label.." "..T("qty"),tostring(t[i])) end
        GameTooltip:AddDoubleLine(T("Received"),tostring(t[5]))
        if t[6]>0 then GameTooltip:AddDoubleLine(T("Cancelled"),tostring(t[6])) end
        GameTooltip:Show()
    end
    local function enter(card)
        if dragging or not card.order then return end
        hover=card
        highlight(card.order.root)
        GameTooltip:SetOwner(card,"ANCHOR_RIGHT")
        paintTooltip(card,now())
    end
    local function leave(card)
        if card and card~=hover then return end
        if hover and GameTooltip:IsOwned(hover) then GameTooltip:Hide() end
        hover=nil
        highlight(nil)
    end
    local trustColors={
        ["Your order"]="8cd1ff",Verified="55ff88",Witnessed="ffdd55",
        Replicated="ff9933",Unverified="ff6655",Conflict="ff4444",["Version mismatch"]="ff8877",
    }
    local lastTick
    local function tick(stamp)
        network:update()
        stamp=stamp or now()
        lastTick=stamp
        if mask and mask:IsShown() then updateTiming(stamp) end
        if quantityMask and quantityMask:IsShown() then quantityMask.supply:refreshBags() end
        if hover and GameTooltip:IsOwned(hover) then paintTooltip(hover,stamp) end
        for _,c in ipairs(cards) do
            local o = c.order
            if o and not o.members then
                c.clock:SetText(duration((o.finished or stamp)-o.posted))
                c.phase:SetText(duration(phaseTime(o,o.stage,stamp)))
                local trust=o.stage==1 and net.trust(o)
                if trust then
                    local color=trustColors[trust]
                    local label=trust=="Version mismatch" and T("Ver. mismatch") or trust
                    c.tag:SetText("|cff"..color..T(label).."|r")
                else
                    c.tag:SetText((net.data and not o.sample and o.stage==2) and (net.pending(o) and T("Pending") or T("Provisional")) or (o.parts and (#o.parts.." "..T("parts")) or B.columns[o.stage]))
                end
            end
        end
    end
    local function render(col)
        local n = #col.items
        col.offset = math.max(0,math.min(col.offset,n-visible))
        col.header:SetText("|cff"..colors[col.index]..B.columns[col.index].."|r  ("..col.orderCount..")")
        col.range:SetText(n>visible and (col.offset+1).."–"..(col.offset+visible).." / "..n or "")
        col.empty:SetText(n==0 and B.empty or "")
        for j,c in ipairs(col.slots) do
            local o = col.items[col.offset+j]
            c.order = o
            if o and net.priority(o) then
                if not c.flag then c.flag=guildFlag(c) end
                c.flag:Show()
                c.edge:SetColorTexture(1,.73,.18,1)
            else
                if c.flag then c.flag:Hide() end
                if o and o.members then c.edge:SetColorTexture(.47,.56,.63,1)
                else c.edge:SetColorTexture(.30,.23,.14,1) end
            end
            local hasNote=commentsFor(data,o)
            if hasNote then c.scroll:Show() else c.scroll:Hide() end
            cardReward(c,o and o.reward,hasNote)
            if o and o.members then
                c.icon:SetTexture(orderIcon(o))
                c.name:SetText((o.expanded and "[-] " or "[+] ")..(o.sample and "[Demo] " or "")..loc.display(o))
                c.qty:SetText("")
                c.people:SetText(#o.members.." "..T("orders").."  •  "..o.count..(o.count==1 and " "..T("customer") or " "..T("customers")))
                c.tag:SetText(o.expanded and T("Collapse") or T("Expand"))
                c.clock:SetText("")
                c.phase:SetText(T("Total:").." "..o.qty)
                c:Show()
            elseif o then
                c.icon:SetTexture(orderIcon(o))
                c.name:SetText((o.sample and "|cffaaaaaa[Demo]|r " or "")..loc.display(o))
                c.qty:SetText(tostring(o.qty))
                c.people:SetText(o.customer..(o.crafter and "  |cffffc444>|r  "..o.crafter or ""))
                c:Show()
            else c:Hide() end
        end
    end
    local ghost=CreateFrame("Frame",nil,w)
    ghost:SetFrameLevel(w:GetFrameLevel()+10)
    ghost:SetSize(214,40)
    fill(ghost,.83,.6,.22,1)
    fill(ghost,.055,.045,.035,.97,2,"BORDER")
    local ghostText=textAt(ghost,"GameFontNormal",8,13,198,"CENTER")
    ghost:Hide()
    local function allowed(o,i)
        return math.abs(o.stage-i)==1 and net.can(o,i>o.stage)
    end
    local function follow()
        local x,y=GetCursorPosition()
        local scale=ghost:GetEffectiveScale()
        ghost:ClearAllPoints()
        ghost:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x/scale+10,y/scale+10)
    end
    ghost:SetScript("OnUpdate",follow)
    local function startDrag(card)
        local o=card.order
        if not o or o.members then return end
        leave()
        dragging=o
        card.moved=true
        ghostText:SetText(loc.display(o).." ×"..o.qty)
        follow()
        ghost:Show()
        for _,col in ipairs(columns) do
            if allowed(o,col.index) then col.target:Show() end
        end
    end
    local function stopDrag(cancel)
        local o=dragging
        dragging=nil
        ghost:Hide()
        local destination
        for i,col in ipairs(columns) do
            col.target:Hide()
            if o and not cancel and allowed(o,i) and col.frame:IsMouseOver() then destination=i end
        end
        if not destination then return end
        request(o,destination>o.stage)
    end
    local function makeColumn(i)
        local p = CreateFrame("Frame",nil,w)
        p:SetPoint("TOPLEFT",18+(i-1)*273,-55)
        p:SetSize(265,438)
        fill(p,.35,.27,.16,1)
        fill(p,.045,.037,.031,1,1,"BORDER")
        parchment(p,2,.20)
        -- Additive blending drops the dark icon backgrounds. Cards cover the art.
        local marks={"INV_Scroll_03","Trade_BlackSmithing","INV_Misc_TreasureChest01"}
        local mark=book.chrome(p,"BORDER","Icons\\"..marks[i],68,268,128,128)
        mark:SetDrawLayer("BORDER",2)
        mark:SetTexCoord(.10,.90,.10,.90)
        mark:SetBlendMode("ADD")
        mark:SetVertexColor(.94,.70,.38,.095)
        -- Last four eighths of a Classic edge texture are the four corner caps.
        for n=0,3 do
            local cap=book.chrome(p,"OVERLAY","DialogFrame\\UI-DialogBox-Border",
                n%2==0 and -3 or 254,n<2 and -3 or 427,14,14)
            cap:SetTexCoord((4+n)/8,(5+n)/8,0,1)
            cap:SetVertexColor(1,.81,.51,.95)
        end
        strip(p,2,2,261,32,.105,.068,.036,"ARTWORK")
        local bar=book.chrome(p,"ARTWORK","QuestFrame\\UI-QuestTitleHighlight",2,2,261,32)
        bar:SetVertexColor(.88,.62,.29,.52)
        strip(p,2,33,261,1,.65,.46,.19,"ARTWORK")
        strip(p,2,34,261,2,.12,.07,.03,"ARTWORK")
        strip(p,2,36,261,1,.38,.25,.10,"ARTWORK")
        local badges={"INV_Misc_Note_01","INV_Hammer_20","INV_Misc_Bag_10"}
        inventorySlot(p,9,8,20):SetTexture("Interface\\Icons\\"..badges[i])
        local col = {index=i,offset=0,items={},slots={},frame=p,expanded={}}
        col.target=fill(p,1,.78,.14,.3,1,"OVERLAY")
        col.target:Hide()
        columns[i] = col
        col.header = textAt(p,"GameFontNormalLarge",37,10,147)
        col.range = textAt(p,"GameFontHighlightSmall",185,13,73,"RIGHT")
        col.empty = textAt(p,"GameFontDisable",0,77,265,"CENTER")
        local function scroll(_,delta)
            if dragging or #col.items<=visible then return end
            leave()
            col.offset = col.offset-delta
            render(col)
            tick()
            for _,c in ipairs(col.slots) do
                if c.order and c:IsMouseOver() then enter(c) break end
            end
        end
        p:EnableMouseWheel(true)
        p:SetScript("OnMouseWheel",scroll)
        for j=1,visible do
            local c = CreateFrame("Frame",nil,p)
            c:SetPoint("TOPLEFT",5,-41-(j-1)*66)
            c:SetSize(255,60)
            c.edge = fill(c,.3,.28,.25,1)
            strip(c,2,2,251,56,.072,.055,.039)
            -- Use the inner area only. The stock quest frame has asymmetric padding.
            strip(c,52,3,200,54,.25,.18,.095)
            strip(c,53,4,198,52,.093,.068,.045)
            local label=book.chrome(c,"BORDER","QuestFrame\\UI-QuestItemNameFrame",53,4,198,52)
            label:SetTexCoord(.15,.86,.23,.58)
            label:SetVertexColor(1,.91,.72,.66)
            strip(c,54,19,196,1,.27,.19,.095,"ARTWORK")
            c.icon=inventorySlot(c,8,11,38)
            c.glow=book.chrome(c,"ARTWORK","Buttons\\UI-Listbox-Highlight2",2,2,251,56)
            c.glow:SetDrawLayer("ARTWORK",2)
            c.glow:SetBlendMode("ADD")
            c.glow:SetVertexColor(1,.73,.24,.33)
            c.glow:Hide()
            c.name = textAt(c,"GameFontNormal",58,5,190)
            c.scroll=c:CreateTexture(nil,"OVERLAY")
            c.scroll:SetTexture("Interface\\Icons\\INV_Scroll_03")
            c.scroll:SetPoint("TOPRIGHT",-5,-3)
            c.scroll:SetSize(16,16)
            c.coin=c:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
            c.coin:SetWordWrap(false)
            c.coin:SetJustifyH("RIGHT")
            c.qty = textAt(c,"NumberFontNormal",3,34,44,"RIGHT")
            c.people = textAt(c,"GameFontHighlightSmall",58,21,188)
            c.tag = textAt(c,"GameFontNormalSmall",58,42,87)
            c.clock = textAt(c,"GameFontHighlightSmall",147,32,99,"RIGHT")
            c.phase = textAt(c,"GameFontNormalSmall",147,43,99,"RIGHT")
            c:EnableMouse(true)
            c:EnableMouseWheel(true)
            c:SetScript("OnMouseWheel",scroll)
            c:SetScript("OnEnter",enter)
            c:SetScript("OnLeave",leave)
            c:RegisterForDrag("LeftButton")
            c:SetScript("OnMouseDown",function(card) card.moved=false end)
            c:SetScript("OnDragStart",startDrag)
            c:SetScript("OnDragStop",function() stopDrag(false) end)
            c:SetScript("OnMouseUp",function(card,key)
                if card.moved or dragging then return end
                if not card.order or (key~="RightButton" and key~="LeftButton") then return end
                leave()
                if card.order.members then
                    local key=card.order.key
                    col.expanded[key]=not col.expanded[key]
                    refresh()
                    return
                end
                open(card.order)
            end)
            col.slots[j],cards[#cards+1] = c,c
        end
    end
    for i=1,#B.columns do makeColumn(i) end
    local tools=CreateFrame("Frame",nil,w)
    tools:SetSize(276,26)
    tools:Hide()
    local browser,settings,workshop
    w.sideTabs=sideTabs(w,function(label,highlightTab)
        if dragging or mask:IsShown() or quantityMask:IsShown() then return end
        if settings then settings:Hide() end
        if workshop then workshop:Hide() end
        if w.basket then w.basket:Hide() end
        if w.history then w.history:Hide() end
        if label=="History" then
            if browser then browser:Hide() end
            if not w.history then w.history=book.historyWindow(w,data,open) end
            w.history:Show()
        elseif label=="Basket" then
            if browser then browser:Hide() end
            if not w.basket then w.basket=book.basketWindow(w,data,open,refresh) end
            w.basket:Show()
        elseif label=="Workshop" then
            if browser then browser:Hide() end
            if not workshop then
                workshop=book.workshop(w,data,open,refresh)
                w.workshop=workshop
            end
            workshop:Show()
        elseif label=="Settings" then
            if browser then browser:Hide() end
            if not settings then
                settings=alerts.settings(w)
                tools:SetParent(settings)
                tools:SetPoint("TOPLEFT",settings,"TOPLEFT",348,-440)
                tools:Show()
            end
            settings:Show()
        elseif label=="Orders" then
            alerts.clear()
            if browser then browser:Hide() end
        elseif browser then
            browser:switchTo(label)
        else
            browser=book.window(w,open,label,highlightTab)
        end
        highlightTab(label)
    end)
    local group=CreateFrame("CheckButton",nil,w,"UICheckButtonTemplate")
    group:SetSize(26,26)
    group:SetPoint("TOPLEFT",174,-507)
    group:SetChecked(data.grouped or false)
    textAt(w,"GameFontNormal",201,514,143):SetText(T("Group by Item"))
    group:SetScript("OnClick",function(self) data.grouped=self:GetChecked() refresh() end)
    local mine=CreateFrame("CheckButton",nil,w,"UICheckButtonTemplate")
    mine:SetSize(26,26)
    mine:SetPoint("TOPLEFT",22,-507)
    mine:SetChecked(data.mine or false)
    textAt(w,"GameFontNormal",49,514,123):SetText(T("My Orders"))
    mine:SetScript("OnClick",function(self) data.mine=self:GetChecked() refresh() end)
    local toggle
    refresh=function(changed)
        if workshop then workshop.dirty=true end
        totals={}
        for _,col in ipairs(columns) do col.items={} end
        local personal={}
        for _,col in ipairs(columns) do personal[col]={} end
        local function include(o)
            loc.onBoard(o)
            summarize(totals,o)
            local col=columns[o.stage]
            if col and (not data.mine or net.owns(o) or net.assigned(o)) then
                table.insert(net.priority(o) and col.items or personal[col],o)
            end
        end
        for _,o in ipairs(data.orders) do include(o) end
        if not prefs.hidden and not data.mine then
            for _,o in ipairs(rows) do include(o) end
        end
        for _,col in ipairs(columns) do
            for _,o in ipairs(personal[col]) do table.insert(col.items,o) end
            if col.index==2 or col.index==3 then changed=workCards(col,changed) end
            col.orderCount=#col.items
            if data.grouped then groupRows(col,changed) end
            if changed then
                for i,o in ipairs(col.items) do
                    if o==changed then col.offset=math.max(0,i-visible) break end
                end
            end
            render(col)
        end
        -- Rows are pooled: scrolling or filtering can replace the order under
        -- a stationary pointer without firing the card's OnEnter/OnLeave.
        if hover then
            local owned=GameTooltip:IsOwned(hover)
            if hover.order and owned then
                highlight(hover.order.root)
            else
                if owned then GameTooltip:Hide() end
                hover=nil
                highlight(nil)
            end
        end
        -- One timer/status repaint after all three columns have committed.
        tick()
        toggle:SetText(prefs.hidden and B.display or B.hide)

    end
    request,quantityMask=quantityDialog(w,data,rows,refresh)
    open,mask,updateTiming=orderDialog(w,data,refresh,rows,request)
    if data==net.data then
        net.refresh=function(root,defer)
            if root then
                if dragging and dragging.root==root then stopDrag(true) end
                if mask:IsShown() and mask.root==root then mask:Hide() end
                if quantityMask:IsShown() and quantityMask.root==root then quantityMask:Hide() end
            end
            if defer then
                net.paintDue=net.paintDue or GetTime()+.5
            else
                net.paintDue=nil
                refresh()
            end
        end
    end
    button(w,width-185,508,162,B.new,function() open(nil,"new") end)
    toggle = button(tools,0,0,134,B.hide,function()
        prefs.hidden = not prefs.hidden
        if not prefs.hidden then data.mine=false mine:SetChecked(false) end
        refresh()
    end)
    button(tools,142,0,132,B.debug,function() w:Hide() show() end)
    w:SetScript("OnUpdate",function()
        local stamp=now()
        if loc.repaint and GetTime()>=loc.repaint then loc.repaint=nil net.rankDirty=true end
        if net.rankDirty and not dragging then net.rankDirty=nil refresh() end
        if lastTick~=stamp then tick(stamp) end
    end)
    w:SetScript("OnShow",function() alerts.clear() fit() tick() end)
    w:SetScript("OnHide",function()
        if w.history then w.history:Hide() end
        if w.basket then w.basket:Hide() end
        if workshop then workshop:Hide() end
        if settings then settings:Hide() end
        w.highlightTab("Orders")
        if browser then browser:Hide() end
        stopDrag(true)
        quantityMask:Hide()
        mask:Hide()
        leave()
    end)
    alerts.clear()
    refresh()
    return w
end
local function positionButton(x,y)
    local length=math.sqrt(x*x+y*y)
    if length<0.001 then return end
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER",Minimap,"CENTER",
        x/length*(Minimap:GetWidth()/2+5),y/length*(Minimap:GetHeight()/2+5))
end
local function restoreButton()
    local p=db.minimap
    if type(p)=="table" and type(p.x)=="number" and type(p.y)=="number"
        and (p.x~=0 or p.y~=0) then positionButton(p.x,p.y)
    else positionButton(-1,-math.sqrt(3)) end
end
local function command(cmd)
    cmd = cmd:lower():match("^%s*(.-)%s*$")
    if cmd=="ua status" then
        if not loc.enabled then return say("UALLF scan inactive.") end
        local counts={data=0,tooltip=0,untranslated=0}
        for _,miss in pairs(loc.misses) do counts[miss.reason]=counts[miss.reason]+1 end
        say(("UALLF: %d cached, %d untranslated, %d item data misses, %d tooltip misses, %d board checks queued."):format(
            countKeys(uaNames),counts.untranslated,counts.data,counts.tooltip,countKeys(loc.priority)))
    elseif cmd=="ua" then
        for _,id in ipairs({929,3827,3575}) do probeUA(id) end
    elseif cmd:match("^ua %d+$") then
        local id=tonumber(cmd:match("%d+"))
        if id>=1 and id<=99999999 then probeUA(id) else say("Invalid item ID.") end
    elseif cmd == "catalog" then say(catalogReport())
    elseif cmd == "ping" then probe("P")
    elseif cmd == "sync" then net.sync() probe("S")
    elseif cmd == "users" then
        say("Last probe: "..networkStatus())
        for name,v in pairs(peers) do say(name.."  v"..v.."  "..(protocols[name] and ("B"..protocols[name]) or "legacy")) end
        incoming(true)
    elseif cmd == "test" then
        db.test = "OPEN x1 #"..time().."-"..db.loads
        persistence = "pending"
        say(db.test.." created locally. Use /reload, then /cterrace to verify.")
    elseif cmd == "clearlogs" then
        resetNetwork()
        db.report = nil
    elseif cmd == "minimap reset" then
        db.minimap=nil
        if minimapButton then restoreButton() minimapButton:Show() end
    elseif cmd == "debug" then
        if board then board:Hide() end
        show()
    elseif cmd == "" then
        if panel then panel:Hide() end
        if not board then board = createBoard()
        elseif board:IsShown() then board:Hide()
        else board:Show() end
    else say("/cterrace  |  /cterrace debug  |  "..L.hint) end
end
local function setupMinimap()
    if not Minimap or minimapButton then return end
    local b=CreateFrame("Button","CraftsmensTerraceMinimapButton",Minimap)
    minimapButton=b
    b:SetSize(32,32)
    b.alert=b:CreateTexture(nil,"OVERLAY",nil,3)
    b.alert:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b.alert:SetSize(46,46)
    b.alert:SetPoint("CENTER",b,"CENTER",0,0)
    b.alert:SetVertexColor(1,.78,.15)
    b.alert:SetBlendMode("ADD")
    if not alerts.last then b.alert:Hide() end
    b:SetFrameLevel(Minimap:GetFrameLevel()+8)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local icon=b:CreateTexture(nil,"ARTWORK")
    icon:SetSize(20,20)
    icon:SetPoint("CENTER")
    if b.CreateMaskTexture and icon.AddMaskTexture then
        local mask=b:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        mask:SetAllPoints(icon)
        icon:SetTexture(emblem)
        icon:SetTexCoord(.08,.92,.08,.92)
        icon:AddMaskTexture(mask)
    elseif SetPortraitToTexture then SetPortraitToTexture(icon,emblem)
    else
        icon:SetSize(15,15)
        icon:SetTexture(emblem)
    end
    local border=b:CreateTexture(nil,"OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54,54)
    border:SetPoint("TOPLEFT")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    restoreButton()
    Minimap:HookScript("OnSizeChanged",restoreButton)
    local dragging=false
    local function leave()
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    end
    b:SetScript("OnEnter",function()
        if dragging then return end
        GameTooltip:SetOwner(b,"ANCHOR_LEFT")
        GameTooltip:AddLine(L.title.."  "..version)
        if alerts.last then GameTooltip:AddLine(alerts.last,1,.82,.25,true) end
        GameTooltip:AddLine(T("Left-click: Toggle order board"),1,1,1)
        GameTooltip:AddLine(T("Right-click: Diagnostics"),1,1,1)
        GameTooltip:AddLine(T("Drag to move around the minimap"),.8,.8,.8)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnClick",function(_,key)
        leave()
        command(key=="RightButton" and "debug" or "")
    end)
    local function move()
        local cx,cy=Minimap:GetCenter()
        if not cx then return end
        local x,y=GetCursorPosition()
        local scale=Minimap:GetEffectiveScale()
        x,y=x/scale-cx,y/scale-cy
        if x*x+y*y<1 then return end
        if type(db.minimap)~="table" then db.minimap={} end
        db.minimap.x,db.minimap.y=x,y
        positionButton(x,y)
    end
    b:SetScript("OnDragStart",function()
        leave()
        dragging=true
        b:SetScript("OnUpdate",move)
    end)
    local function stop()
        dragging=false
        b:SetScript("OnUpdate",nil)
    end
    b:SetScript("OnDragStop",stop)
    b:SetScript("OnHide",stop)
end
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent",function(_,event,first,msg,channel,sender)
    if event == "ADDON_LOADED" then
        if first ~= addon or db then return end
        storage = "loaded"
        local previous=CraftsmensTerraceDB
        if type(CraftsmensTerraceDB) ~= "table" then
            storage = CraftsmensTerraceDB == nil and "new" or "invalid, reset"
            CraftsmensTerraceDB = {}
        end
        db = CraftsmensTerraceDB
        if previous~=nil and previous~=db then net.quarantine("SavedVariables",previous) end
        for _,key in ipairs({"catalog","learnedRecipes","localBoards","guildBoards","directories",
                             "notifications","baskets"}) do net.ensure(db,key) end
        for name,directory in pairs(db.directories) do
            if type(directory)=="table" then
                for key,t in pairs(directory) do
                    if type(t)~="table" or type(t.recipes)~="table" then
                        net.quarantine("directory/"..tostring(name).."/"..tostring(key),t)
                        directory[key]=nil
                    end
                end
            end
        end
        for key in pairs(db.localBoards) do
            local localBoard=net.ensure(db.localBoards,key)
            net.normalizeBoard(localBoard,key)
            for i=#localBoard.orders,1,-1 do
                local o=localBoard.orders[i]
                if type(o)~="table" or type(o.stage)~="number" or type(o.qty)~="number"
                    or not o.id or not o.item then
                    net.quarantine("local order/"..key,table.remove(localBoard.orders,i))
                end
            end
        end
        catalog=net.ensure(db.catalog,GetLocale())
        -- Previous versions only tagged recipe outputs and enchants.
        for key,entry in pairs(catalog) do
            if type(entry)~="table" then
                net.quarantine("catalog/"..tostring(key),entry)
                catalog[key]=nil
            elseif entry.profession then
                addProfession(entry,"createdBy",entry.profession)
                entry.profession=nil
            end
        end
        migrateBoards(db.localBoards)
        db.loads = (tonumber(db.loads) or 0)+1
        persistence = type(db.test) == "string" and "restored" or "untested"
        SLASH_CRAFTSMENSTERRACE1 = "/cterrace"
        SLASH_CRAFTSMENSTERRACE2 = "/craftsmen"
        SlashCmdList.CRAFTSMENSTERRACE = command
        registerPrefix()
        frame:RegisterEvent("PLAYER_LOGIN")
        frame:RegisterEvent("PLAYER_GUILD_UPDATE")
        frame:RegisterEvent("GUILD_ROSTER_UPDATE")
        frame:RegisterEvent("PLAYER_LOGOUT")
        frame:RegisterEvent("PLAYER_REGEN_DISABLED")
        frame:RegisterEvent("PLAYER_REGEN_ENABLED")
        for _,e in ipairs({"TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED",
            "TRADE_SKILL_CLOSE","BANKFRAME_OPENED","GET_ITEM_INFO_RECEIVED","SPELL_DATA_LOAD_RESULT",
            "CRAFT_SHOW","CRAFT_UPDATE","CRAFT_CLOSE","BAG_UPDATE_DELAYED"}) do
            pcall(frame.RegisterEvent,frame,e)
        end
    elseif event=="PLAYER_REGEN_DISABLED" then
        alerts.combat=true
        alerts.pause()
    elseif event=="PLAYER_REGEN_ENABLED" then
        alerts.combat=false
        alerts.resume=GetTime()+1.5
    elseif event=="BAG_UPDATE_DELAYED" then
        if board and board.workshop then board.workshop.dirty=true end
    elseif event=="BANKFRAME_OPENED" then scanBags(true)
    elseif event=="GET_ITEM_INFO_RECEIVED" then
        if loc.waitingItems[first] then
            loc.waitingItems[first]=nil
            if msg then loc.repaint=loc.repaint or GetTime()+.6 end
        end
        if pending[first] and msg then readItem(first) end
    elseif event=="SPELL_DATA_LOAD_RESULT" then
        local label=book.waitingSpells[first]
        if label and msg then book.enchant(first,label) end
        book.waitingSpells[first]=nil
    elseif event=="CRAFT_SHOW" or event=="CRAFT_UPDATE" then
        if GetNumCrafts and GetCraftInfo then queueRecipes(true) end
    elseif event=="TRADE_SKILL_CLOSE" or event=="CRAFT_CLOSE" then scanRound=scanRound+1
    elseif event=="TRADE_SKILL_SHOW" or event=="TRADE_SKILL_LIST_UPDATE" or event=="TRADE_SKILL_DATA_SOURCE_CHANGED" then
        queueRecipes()
    elseif event=="GUILD_ROSTER_UPDATE" then
        net.invalidateRanks()
    elseif event=="PLAYER_LOGIN" or event=="PLAYER_GUILD_UPDATE" then
        if event=="PLAYER_LOGIN" then loc.start() end
        guildChanged()
        net.activate()
        net.invalidateRanks()
        local request=C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster
        if request and IsInGuild() then pcall(request) end
        if event=="PLAYER_LOGIN" then setupMinimap() scanBags(false) reviewCatalog() end
    elseif event == "PLAYER_LOGOUT" then report()
    elseif event=="CHAT_MSG_ADDON" and first==prefix and channel=="GUILD" then
        if type(msg)=="string" and msg:sub(1,3)=="B6:" then net.receive(msg,sender)
        else onMessage(msg,sender) end
    end
end)
