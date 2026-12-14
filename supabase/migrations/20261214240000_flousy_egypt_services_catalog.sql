-- FLOUSY Egypt: Egypt-only service catalogue. This is a catalogue, not a payment or fulfillment connector.
create table if not exists public.egypt_service_categories (
  id text primary key,
  name_ar text not null,
  subtitle_ar text not null default '',
  icon_key text not null default 'grid',
  sort_order integer not null default 100,
  is_visible boolean not null default true
);

create table if not exists public.egypt_services (
  id text primary key,
  category_id text not null references public.egypt_service_categories(id) on delete restrict,
  name_ar text not null,
  name_en text not null default '',
  description_ar text not null,
  input_schema jsonb not null default '[]'::jsonb,
  integration_status text not null default 'partner_required'
    check (integration_status in ('partner_required','implementation_pending','testing','live','paused')),
  sale_enabled boolean not null default false,
  is_visible boolean not null default true,
  sort_order integer not null default 100,
  updated_at timestamptz not null default now(),
  constraint egypt_services_input_schema_array check (jsonb_typeof(input_schema) = 'array')
);

create index if not exists egypt_services_category_sort_idx
  on public.egypt_services(category_id, sort_order, name_ar);

create table if not exists public.egypt_payment_methods (
  id text primary key,
  name_ar text not null,
  description_ar text not null,
  gateway_candidate text not null default '',
  integration_status text not null default 'not_configured'
    check (integration_status in ('not_configured','contract_required','testing','live','paused')),
  is_enabled boolean not null default false,
  sort_order integer not null default 100,
  is_visible boolean not null default true
);

alter table public.egypt_service_categories enable row level security;
alter table public.egypt_services enable row level security;
alter table public.egypt_payment_methods enable row level security;

drop policy if exists "egypt_categories_public_visible" on public.egypt_service_categories;
create policy "egypt_categories_public_visible"
  on public.egypt_service_categories for select to anon, authenticated
  using (is_visible);

drop policy if exists "egypt_services_public_visible" on public.egypt_services;
create policy "egypt_services_public_visible"
  on public.egypt_services for select to anon, authenticated
  using (is_visible);

drop policy if exists "egypt_payments_public_visible" on public.egypt_payment_methods;
create policy "egypt_payments_public_visible"
  on public.egypt_payment_methods for select to anon, authenticated
  using (is_visible);

grant select on public.egypt_service_categories, public.egypt_services,
  public.egypt_payment_methods to anon, authenticated;
revoke insert, update, delete on public.egypt_service_categories,
  public.egypt_services, public.egypt_payment_methods from anon, authenticated;
grant all privileges on public.egypt_service_categories, public.egypt_services,
  public.egypt_payment_methods to service_role;

insert into public.egypt_service_categories (id,name_ar,subtitle_ar,icon_key,sort_order) values
 ('games','شحن الألعاب','شدات وجواهر وبطاقات الألعاب','gamepad-2',10),
 ('mobile','شحن الموبايل','رصيد وباقات وفواتير الشبكات','smartphone',20),
 ('internet','الإنترنت المنزلي','تجديد الباقات والإنترنت الأرضي وكروت الواي فاي','wifi',30),
 ('utilities','الكهرباء والمرافق','كروت الكهرباء والمياه والغاز والفواتير','plug-zap',40),
 ('bills','فواتير وخدمات أخرى','أقساط وتعليم وتأمين واشتراكات','receipt-text',50)
on conflict (id) do update set name_ar=excluded.name_ar,subtitle_ar=excluded.subtitle_ar,icon_key=excluded.icon_key,sort_order=excluded.sort_order,is_visible=true;

insert into public.egypt_services
(id,category_id,name_ar,name_en,description_ar,input_schema,integration_status,sale_enabled,is_visible,sort_order)
values
('pubg-uc','games','شحن شدات PUBG Mobile','PUBG Mobile UC','شحن شدات ببجي باستخدام Player ID فقط. الباقات والأسعار ستظهر بعد اعتماد المورد المصري.','[{"key":"player_id","label":"Player ID","type":"text","required":true}]','partner_required',false,true,10),
('freefire-diamonds','games','جواهر Free Fire','Free Fire Diamonds','شحن جواهر فري فاير إلى حسابك عبر معرّف اللاعب، بعد ربط مورد معتمد.','[{"key":"player_id","label":"Player ID","type":"text","required":true}]','partner_required',false,true,20),
('mobile-legends','games','ألماس Mobile Legends','Mobile Legends Diamonds','شحن ألماس موبايل ليجندز حسب المنطقة ومعرّف اللاعب.','[{"key":"player_id","label":"معرّف اللاعب","type":"text","required":true},{"key":"zone_id","label":"Zone ID","type":"text","required":true}]','partner_required',false,true,30),
('roblox','games','Roblox Robux','Roblox','بطاقات أو شحن روبلوكس وفق بلد الحساب والمنطقة.','[{"key":"account_email","label":"بريد الحساب أو المعرّف حسب المنتج","type":"text","required":true}]','partner_required',false,true,40),
('playstation','games','بطاقات PlayStation Store','PlayStation Store','بطاقات PSN مع اختيار منطقة الحساب (مصر/أمريكا/السعودية وغيرها حسب توافر المورد).','[{"key":"region","label":"منطقة الحساب","type":"select","required":true}]','partner_required',false,true,50),
('xbox','games','بطاقات Xbox','Xbox Gift Cards','بطاقات Xbox حسب منطقة الحساب وتوفر المنتج لدى المورد.','[{"key":"region","label":"منطقة الحساب","type":"select","required":true}]','partner_required',false,true,60),
('steam','games','Steam Wallet','Steam Wallet','شحن محفظة Steam أو شراء بطاقة رقمية متوافقة مع منطقة الحساب.','[{"key":"region","label":"منطقة الحساب","type":"select","required":true}]','partner_required',false,true,70),
('fc-points','games','FC Points','EA SPORTS FC','نقاط FC حسب المنصة والمنطقة.','[{"key":"platform","label":"المنصة","type":"select","required":true},{"key":"region","label":"المنطقة","type":"select","required":true}]','partner_required',false,true,80),
('fortnite','games','Fortnite V-Bucks','Fortnite','بطاقات أو شحن V-Bucks حسب منصة ومنطقة الحساب.','[{"key":"platform","label":"المنصة","type":"select","required":true},{"key":"region","label":"المنطقة","type":"select","required":true}]','partner_required',false,true,90),
('valorant','games','Valorant Points','Valorant','نقاط Valorant حسب منطقة Riot والحساب.','[{"key":"riot_id","label":"Riot ID","type":"text","required":true},{"key":"region","label":"منطقة الحساب","type":"select","required":true}]','partner_required',false,true,100),

('vodafone-mobile','mobile','شحن فودافون','Vodafone Egypt','شحن رصيد فودافون أو باقات الموبايل أو كروت الفكة.','[{"key":"mobile_number","label":"رقم الموبايل","type":"tel","required":true},{"key":"service_type","label":"نوع الشحن","type":"select","required":true}]','partner_required',false,true,10),
('orange-mobile','mobile','شحن أورنج','Orange Egypt','شحن رصيد أورنج وتجديد أو إضافة باقة حسب الخدمات المتاحة من المورد.','[{"key":"mobile_number","label":"رقم الموبايل","type":"tel","required":true},{"key":"service_type","label":"نوع الشحن","type":"select","required":true}]','partner_required',false,true,20),
('etisalat-mobile','mobile','شحن e& مصر','e& Egypt','شحن رصيد أو باقات e& مصر.','[{"key":"mobile_number","label":"رقم الموبايل","type":"tel","required":true},{"key":"service_type","label":"نوع الشحن","type":"select","required":true}]','partner_required',false,true,30),
('we-mobile','mobile','شحن WE موبايل','WE Mobile','شحن رصيد أو باقات WE للموبايل.','[{"key":"mobile_number","label":"رقم الموبايل","type":"tel","required":true},{"key":"service_type","label":"نوع الشحن","type":"select","required":true}]','partner_required',false,true,40),
('mobile-bills','mobile','سداد فاتورة الموبايل','Mobile Bills','الاستعلام عن الفاتورة ثم السداد من خلال مزود التحصيل بعد التفعيل.','[{"key":"mobile_number","label":"رقم الموبايل","type":"tel","required":true},{"key":"operator","label":"الشبكة","type":"select","required":true}]','partner_required',false,true,50),

('we-internet','internet','تجديد WE إنترنت أرضي','WE Home Internet','سداد وتجديد باقة WE الأرضي أو شراء إضافات إنترنت عند إتاحة الخدمة.','[{"key":"landline_number","label":"رقم التليفون الأرضي بكود المحافظة","type":"tel","required":true}]','partner_required',false,true,10),
('vodafone-internet','internet','تجديد Vodafone Home DSL','Vodafone Home Internet','تجديد باقة فودافون للإنترنت المنزلي أو إضافة باقة.','[{"key":"account_number","label":"رقم الخدمة أو الحساب","type":"text","required":true}]','partner_required',false,true,20),
('orange-internet','internet','تجديد Orange Home Internet','Orange Home Internet','سداد أو تجديد باقة أورنج المنزلية حسب الخدمة التي يوفرها المورد.','[{"key":"account_number","label":"رقم الخدمة أو الحساب","type":"text","required":true}]','partner_required',false,true,30),
('etisalat-internet','internet','تجديد e& Home Internet','e& Home Internet','سداد أو تجديد الإنترنت المنزلي من e& عند توافر كود الخدمة لدى المورد.','[{"key":"account_number","label":"رقم الخدمة أو الحساب","type":"text","required":true}]','partner_required',false,true,40),
('wifi-cards','internet','كروت شحن الواي فاي والإنترنت','Wi-Fi / Internet Cards','إضافة كروت شحن أو قسائم إنترنت للأنظمة المدعومة فقط؛ نحدد الأنواع بعد اتفاق المورد.','[{"key":"provider","label":"الشركة أو نوع الكارت","type":"text","required":true}]','partner_required',false,true,50),
('landline-bill','internet','فاتورة الخط الأرضي','WE Landline','الاستعلام وسداد فاتورة الخط الأرضي من خلال مزود تحصيل معتمد.','[{"key":"landline_number","label":"رقم الأرضي بكود المحافظة","type":"tel","required":true}]','partner_required',false,true,60),

('electricity-nfc','utilities','شحن كارت الكهرباء NFC','Prepaid Electricity NFC','شحن كارت العداد مسبق الدفع بقراءة NFC على هاتف متوافق وبعد دمج SDK معتمد. ليس متاحًا من المتصفح وحده.','[{"key":"meter_company","label":"شركة الكهرباء","type":"select","required":true},{"key":"meter_type","label":"نوع الكارت أو العداد","type":"select","required":true}]','partner_required',false,true,10),
('electricity-bill','utilities','فاتورة الكهرباء','Electricity Bill','عرض وسداد فواتير الكهرباء للشركات المتاحة من مزود التحصيل.','[{"key":"account_number","label":"رقم المشترك أو كود السداد","type":"text","required":true},{"key":"electricity_company","label":"شركة الكهرباء","type":"select","required":true}]','partner_required',false,true,20),
('water-nfc','utilities','شحن كارت المياه','Prepaid Water NFC','شحن كروت المياه مسبقة الدفع للأنواع والشركات المدعومة بعد التعاقد وتوفير NFC المناسب.','[{"key":"water_company","label":"شركة المياه","type":"select","required":true}]','partner_required',false,true,30),
('water-bill','utilities','فاتورة المياه','Water Bill','الاستعلام وسداد فاتورة المياه للشركات المشاركة.','[{"key":"account_number","label":"رقم المشترك أو كود السداد","type":"text","required":true},{"key":"water_company","label":"شركة المياه","type":"select","required":true}]','partner_required',false,true,40),
('gas-bill','utilities','فاتورة الغاز','Gas Bill','سداد خدمات بتروتريد وغازتك/طاقة وناتجاس حسب التغطية الفعلية لمزود التحصيل.','[{"key":"account_number","label":"رقم المشترك أو كود السداد","type":"text","required":true},{"key":"gas_provider","label":"شركة الغاز","type":"select","required":true}]','partner_required',false,true,50),
('gas-nfc','utilities','شحن كارت الغاز NFC','Prepaid Gas NFC','شحن كروت الغاز للعدادات المدعومة فقط بعد توفر تكامل معتمد وNFC.','[{"key":"gas_provider","label":"شركة الغاز","type":"select","required":true}]','partner_required',false,true,60),

('installments','bills','سداد الأقساط','Installments','سداد أقساط الجهات المتعاقد معها فقط، مع إظهار اسم الجهة والمبلغ قبل التأكيد.','[{"key":"provider","label":"جهة التقسيط","type":"select","required":true},{"key":"reference","label":"رقم العقد أو كود السداد","type":"text","required":true}]','partner_required',false,true,10),
('education','bills','مصاريف التعليم والجامعات','Education Fees','سداد مصاريف الجهات التعليمية المشاركة بعد تفعيل مزود الخدمة.','[{"key":"institution","label":"الجامعة أو الجهة التعليمية","type":"text","required":true},{"key":"student_reference","label":"رقم الطالب أو كود السداد","type":"text","required":true}]','partner_required',false,true,20),
('insurance','bills','أقساط التأمين','Insurance','سداد أقساط شركات التأمين المشاركة فقط.','[{"key":"provider","label":"شركة التأمين","type":"text","required":true},{"key":"reference","label":"رقم الوثيقة أو كود السداد","type":"text","required":true}]','partner_required',false,true,30),
('tv-subscriptions','bills','اشتراكات التلفزيون وbeIN','TV Subscriptions','تجديد اشتراكات القنوات والخدمات التلفزيونية المرخصة حسب المورد.','[{"key":"subscriber_number","label":"رقم المشترك","type":"text","required":true}]','partner_required',false,true,40),
('donations','bills','التبرعات','Donations','تبرع للجهات المسجلة والمشاركة فقط مع إيصال رسمي من جهة التحصيل.','[{"key":"charity","label":"الجهة","type":"select","required":true}]','partner_required',false,true,50),
('syndicates','bills','النقابات والاشتراكات','Syndicates','سداد رسوم النقابات والأندية والاشتراكات المتاحة.','[{"key":"provider","label":"الجهة","type":"text","required":true},{"key":"reference","label":"رقم العضوية أو كود السداد","type":"text","required":true}]','partner_required',false,true,60)
on conflict (id) do update set
 category_id=excluded.category_id,name_ar=excluded.name_ar,name_en=excluded.name_en,
 description_ar=excluded.description_ar,input_schema=excluded.input_schema,
 is_visible=true,sort_order=excluded.sort_order,updated_at=now();

insert into public.egypt_payment_methods (id,name_ar,description_ar,gateway_candidate,integration_status,is_enabled,sort_order) values
('meeza','ميزة','بطاقات ميزة والمحافظ التي تقبلها بوابة التاجر بعد التعاقد.','بنك مستحوذ / مزود خدمة معتمد','contract_required',false,10),
('mobile-wallets','المحافظ الإلكترونية المصرية','Vodafone Cash وOrange Cash وe& money وWE Pay والمحافظ البنكية التي يدعمها عقد التاجر.','Paymob أو مزود تحصيل معتمد','contract_required',false,20),
('bank-cards-eg','البطاقات البنكية','بطاقات الخصم والائتمان والمدفوعة مقدمًا الصادرة في مصر، حسب قبول بوابة الدفع.','Paymob أو مزود تحصيل معتمد','contract_required',false,30),
('fawry-reference','فوري / كود دفع','إنشاء كود دفع ثم السداد من شبكة فوري بعد تفعيل حساب التاجر وتأكيد حالة العملية إلكترونيًا.','FawryPay أو مزود معتمد','contract_required',false,40)
on conflict (id) do update set name_ar=excluded.name_ar,description_ar=excluded.description_ar,
gateway_candidate=excluded.gateway_candidate,sort_order=excluded.sort_order,is_visible=true;

comment on table public.egypt_services is 'Egypt-only public service catalogue; sale_enabled stays false until an approved provider integration has passed production tests.';
comment on table public.egypt_payment_methods is 'Payment rails intended for Egyptian merchants; enabled only after contracting and webhook verification.';
