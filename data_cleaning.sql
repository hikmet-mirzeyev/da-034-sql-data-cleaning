-- DA-034: SQL ilə Veri Təmizləmə və Keyfiyyət Yoxlaması — E-Commerce Datası

-- Hissə 1: Yükləmə
-- Xam cədvəldəki sətir sayı
SELECT COUNT(*) FROM raw_transactions;

-- Kodlaşdırma yoxlaması £ işarəsi düzgün görünməsi
SELECT DISTINCT Description
FROM raw_transactions
WHERE Description LIKE '%Gift Voucher%';

-- Sütunların yüklənmə növləri
SELECT typeof(InvoiceNo), typeof(StockCode), typeof(Quantity),
       typeof(InvoiceDate), typeof(UnitPrice), typeof(CustomerID)
FROM raw_transactions
LIMIT 1;

-- Tarix formatı ay/gün/il saat:dəqiqə
SELECT InvoiceDate FROM raw_transactions LIMIT 5;


-- Hissə 2: Profilləmə (Datanı Tanımaq)
-- Ümumi sətir sayı, unikal sifariş (InvoiceNo) sayı, unikal müştəri sayı, unikal məhsul kodu sayı, unikal ölkə sayı
SELECT COUNT(*) AS setir_sayi,
       COUNT(DISTINCT InvoiceNo) AS unikal_sifaris,
       COUNT(DISTINCT CustomerID) AS unikal_musteri,
       COUNT(DISTINCT StockCode) AS unikal_mehsul_kodu,
       COUNT(DISTINCT Country) AS unikal_olke
FROM raw_transactions;

-- Boş mətn nəzərə alınmadan unikal müştəri sayı
SELECT COUNT(DISTINCT CustomerID)AS unikal_musteri
FROM raw_transactions
WHERE CustomerID <> '';

-- unikal müştəri sayı ilk düsturda 4373 göstərr amma ikincidə 4372 bu ona görədirki ilk düsturda cədvəl boşluq olan xananıda nəzərə alaraq hesablayır

-- Tarixlərin ən erkən və ən gec dəyəri
SELECT MIN(InvoiceDate), MAX(InvoiceDate) FROM raw_transactions;

-- Hər sütun üçün boş dəyər sayı və faizi. NULL ilə boş mətnin ('') fərqini araşdır və hər ikisini ayrıca say
SELECT 'InvoiceNo' AS sutun,
       SUM(InvoiceNo IS NULL) AS null_sayi,
       SUM(InvoiceNo = '') AS bos_metn_sayi,
       ROUND(100.0 * SUM(InvoiceNo IS NULL OR InvoiceNo = '') / COUNT(*), 2) AS bos_faiz
FROM raw_transactions
UNION ALL
SELECT 'StockCode', SUM(StockCode IS NULL), SUM(StockCode = ''),
       ROUND(100.0 * SUM(StockCode IS NULL OR StockCode = '') / COUNT(*), 2) FROM raw_transactions
UNION ALL
SELECT 'Description', SUM(Description IS NULL), SUM(Description = ''),
       ROUND(100.0 * SUM(Description IS NULL OR Description = '') / COUNT(*), 2) FROM raw_transactions
UNION ALL
SELECT 'Quantity', SUM(Quantity IS NULL),SUM(Quantity = ''),
       ROUND(100.0 * SUM(Quantity IS NULL OR Quantity = '') / COUNT(*), 2) FROM raw_transactions
UNION ALL
SELECT 'InvoiceDate', SUM(InvoiceDate IS NULL),SUM(InvoiceDate = ''),
       ROUND(100.0 * SUM(InvoiceDate IS NULL OR InvoiceDate = '') / COUNT(*), 2) FROM raw_transactions
UNION ALL
SELECT 'UnitPrice', SUM(UnitPrice IS NULL), SUM(UnitPrice = ''),
       ROUND(100.0 * SUM(UnitPrice IS NULL OR UnitPrice = '') / COUNT(*), 2) FROM raw_transactions
UNION ALL
SELECT 'CustomerID', SUM(CustomerID IS NULL),SUM(CustomerID = ''),
       ROUND(100.0 * SUM(CustomerID IS NULL OR CustomerID = '') / COUNT(*), 2) FROM raw_transactions
UNION ALL
SELECT 'Country', SUM(Country IS NULL), SUM(Country = ''),
       ROUND(100.0 * SUM(Country IS NULL OR Country = '') / COUNT(*), 2) FROM raw_transactions;
	   
-- Quantity və UnitPrice üçün minimum, maksimum, ortalama
SELECT MIN(CAST(Quantity AS INTEGER))AS min_miqdar,
       MAX(CAST(Quantity AS INTEGER))AS max_miqdar,
       ROUND(AVG(CAST(Quantity AS INTEGER)), 2) AS ort_miqdar,
       MIN(CAST(UnitPrice AS REAL)) AS min_qiymet,
       MAX(CAST(UnitPrice AS REAL)) AS max_qiymet,
       ROUND(AVG(CAST(UnitPrice AS REAL)), 2) AS ort_qiymet
FROM raw_transactions;

-- Neçə sətirdə Quantity mənfidir? Neçə sətirdə UnitPrice sıfır və ya mənfidir?
SELECT SUM(CAST(Quantity AS INTEGER) < 0) AS menfi_miqdar,
       SUM(CAST(UnitPrice AS REAL) = 0) AS sifir_qiymet,
       SUM(CAST(UnitPrice AS REAL) < 0) AS menfi_qiymet,
       SUM(CAST(UnitPrice AS REAL) <= 0) AS sifir_ve_ya_menfi_qiymet
FROM raw_transactions;

-- Hissə 3: Problemlərin Aşkarlanması
-- Ləğv/iadə sifarişləri: InvoiceNo "C" hərfi ilə başlayanlar. Bunların Quantity dəyəri ilə əlaqəsi varmı?
-- Ləğv sifarişləri: sətir sayı, sifariş sayı və miqdarın işarəsi
SELECT COUNT(*)                            AS setir_sayi,
       COUNT(DISTINCT InvoiceNo)           AS sifaris_sayi,
       SUM(CAST(Quantity AS INTEGER) < 0)  AS menfi_miqdar,
       SUM(CAST(Quantity AS INTEGER) >= 0) AS musbet_miqdar
FROM raw_transactions
WHERE substr(InvoiceNo, 1, 1) = 'C';

-- Nümunə: ±80 995 ədədlik sifariş və onun ləğvi
SELECT InvoiceNo, StockCode, Description, Quantity, InvoiceDate, UnitPrice, CustomerID
FROM raw_transactions
WHERE CAST(Quantity AS INTEGER) IN (80995, -80995);

-- Rəqəmlə başlamayan bütün sifariş prefiksləri
SELECT substr(InvoiceNo, 1, 1) AS prefiks, COUNT(*) AS setir_sayi
FROM raw_transactions
WHERE InvoiceNo NOT GLOB '[0-9]*'
GROUP BY prefiks;

-- Mənfi miqdar, "C"-siz: İadə kimi görünməyən mənfi miqdarlı sətirlər varmı? Onlara nə olduğunu Description-dan çıxarmağa çalış
-- "C"-siz mənfi miqdarlı sətirlər: say və xüsusiyyətlər
SELECT COUNT(*) AS setir_sayi,
       SUM(CAST(UnitPrice AS REAL) = 0) AS sifir_qiymetli,
       SUM(CustomerID = '') AS musterisiz,
       SUM(Description = '') AS tesvirsiz
FROM raw_transactions
WHERE CAST(Quantity AS INTEGER) < 0
  AND substr(InvoiceNo, 1, 1) <> 'C';

-- Bu sətirlərin təsvirləri (ən çox rast gələnlər)
SELECT Description, COUNT(*) AS say
FROM raw_transactions
WHERE CAST(Quantity AS INTEGER) < 0
  AND substr(InvoiceNo, 1, 1) <> 'C'
GROUP BY Description
ORDER BY say DESC
LIMIT 15;

-- Sıfır/mənfi qiymət: Bu sətirlərin Description-ına bax. Hansı mənalıdır, hansı təmizlənməlidir?
-- Sıfır qiymətli sətirlərin növlərə görə bölgüsü
SELECT CASE
           WHEN CAST(Quantity AS INTEGER) < 0 THEN '1. Anbar düzəlişi (mənfi miqdar)'
           WHEN Description = '' THEN '2. Təsvirsiz'
           WHEN CustomerID = ''  THEN '3. Təsvirli, amma müştərisiz'
           ELSE  '4. Təsvirli və müştərili'
       END AS nov,
       COUNT(*) AS setir_sayi
FROM raw_transactions
WHERE CAST(UnitPrice AS REAL) = 0
GROUP BY nov
ORDER BY nov;

-- Sıfır qiymətli, müsbət miqdarlı, müştərisi olan sətirlər (4-cü qrup)
SELECT InvoiceNo, StockCode, Description, Quantity, UnitPrice, CustomerID
FROM raw_transactions
WHERE CAST(UnitPrice AS REAL) = 0
  AND CAST(Quantity AS INTEGER) > 0
  AND CustomerID <> '';

-- Mənfi qiymətli sətirlər
SELECT * FROM raw_transactions WHERE CAST(UnitPrice AS REAL) < 0;

-- Məhsul olmayan kodlar: StockCode-da real məhsul olmayan xidmət kodları ola bilər (çatdırılma, bank haqqı, əl ilə düzəliş, endirim kimi). Hansı kodlar bunlardır? Hansı kriteriya ilə tapdın?
-- 5 rəqəmlə başlamayan StockCode-lar (şübhəli kodlar)
-- real məhsul kodları 5 rəqəmdən ibarətdir bəzən sonunda hərf olur
SELECT StockCode,
       MIN(Description) AS numune_tesvir,
       COUNT(*) AS setir_sayi
FROM raw_transactions
WHERE StockCode NOT GLOB '[0-9][0-9][0-9][0-9][0-9]*'
GROUP BY StockCode
ORDER BY setir_sayi DESC;

-- Xidmət kodlarına aid yekun siyahı və sətir sayı
-- DCGS* və PADS real məhsul olduğu üçün siyahıya daxil edilmiyib
SELECT StockCode, COUNT(*) AS setir_sayi
FROM raw_transactions
WHERE StockCode IN ('POST', 'DOT', 'C2', 'M', 'm', 'D', 'S',
                    'BANK CHARGES', 'AMAZONFEE', 'CRUK', 'B')
   OR StockCode GLOB 'gift_0001_*'
GROUP BY StockCode
ORDER BY setir_sayi DESC;

-- Boş və qeyri-adi Description: Boş, yalnız boşluqdan ibarət, və ya şübhəli mətnlər
-- Boş, NULL və yalnız boşluqdan ibarət Description
SELECT SUM(Description IS NULL) AS null_sayi,
       SUM(Description = '') AS bos_metn,
       SUM(Description <> '' AND trim(Description) = '') AS yalniz_bosluq
FROM raw_transactions;

-- Boş təsvirli sətirlərin qiyməti
SELECT COUNT(*) AS setir_sayi, SUM(CAST(UnitPrice AS REAL) = 0) AS sifir_qiymetli
FROM raw_transactions
WHERE Description = '';

-- Kiçik hərf olan təsvirlər (məhsul adları adətən BÖYÜK hərflə yazılır)
SELECT Description,
       COUNT(*) AS setir_sayi,
       SUM(CAST(UnitPrice AS REAL) > 0) AS qiymetli_setir
FROM raw_transactions
WHERE Description <> ''
  AND Description <> upper(Description)
GROUP BY Description
ORDER BY setir_sayi DESC;

-- Boş CustomerID: Sətirlərin neçə faizidir? Bu sətirlər hansı ölkələrə və hansı sifarişlərə aiddir?
-- Boş CustomerID olan sətirlərin ölkələr üzrə bölgüsü
SELECT Country,
       COUNT(*) AS setir_sayi,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM raw_transactions WHERE CustomerID = ''), 2) AS pay_faiz
FROM raw_transactions
WHERE CustomerID = ''
GROUP BY Country
ORDER BY setir_sayi DESC;

-- Boş CustomerID olan sifarişlər: neçə sifariş, və qarışıq sifariş varmı?
-- (qarışıq sifariş = bəzi sətirlərində müştəri var, bəzilərində yox)
SELECT
    (SELECT COUNT(DISTINCT InvoiceNo) FROM raw_transactions WHERE CustomerID = '') AS musterisiz_sifaris,
    (SELECT COUNT(*) FROM (
        SELECT InvoiceNo
        FROM raw_transactions
        GROUP BY InvoiceNo
        HAVING SUM(CustomerID = '') > 0 AND SUM(CustomerID <> '') > 0
    )) AS qarisiq_sifaris;

-- Müştərisiz sətirlərin gəlirdəki payı
SELECT ROUND(100.0 * SUM(CASE WHEN CustomerID = ''
                              THEN CAST(Quantity AS INTEGER) * CAST(UnitPrice AS REAL) END)
             / SUM(CAST(Quantity AS INTEGER) * CAST(UnitPrice AS REAL)), 2) AS gelir_payi_faiz
FROM raw_transactions;

-- Dublikatlar: Bütün sütunları eyni olan sətirləri tap. Sonra düşün: eyni sifarişdə eyni məhsulun iki sətrə düşməsi həmişə səhvdirmi, yoxsa qanuni ola bilərmi? Mövqeyini əsaslandır
-- Tam dublikatlar: bütün 8 sütunu eyni olan sətir qrupları
SELECT COUNT(*) AS dublikat_qrupu,
       SUM(say) AS bu_qruplardaki_setir,
       SUM(say - 1) AS artiq_nusxe
FROM (
    SELECT COUNT(*) AS say
    FROM raw_transactions
    GROUP BY InvoiceNo, StockCode, Description, Quantity,
             InvoiceDate, UnitPrice, CustomerID, Country
    HAVING COUNT(*) > 1
);

-- Ən çox təkrarlanan sətirlər (nümunə)
SELECT InvoiceNo, StockCode, Description, Quantity, InvoiceDate, UnitPrice, CustomerID,
       COUNT(*) AS tekrar
FROM raw_transactions
GROUP BY InvoiceNo, StockCode, Description, Quantity,
         InvoiceDate, UnitPrice, CustomerID, Country
HAVING COUNT(*) > 1
ORDER BY tekrar DESC
LIMIT 10;

-- Eyni sifarişdə eyni məhsulun bir neçə sətri, amma fərqli miqdar və ya qiymətlə
SELECT COUNT(*) AS bele_cutler
FROM (
    SELECT InvoiceNo, StockCode
    FROM raw_transactions
    GROUP BY InvoiceNo, StockCode
    HAVING COUNT(*) > 1
       AND (COUNT(DISTINCT Quantity) > 1 OR COUNT(DISTINCT UnitPrice) > 1)
);

-- Dublikatlar haqqında mövqe:
-- Eyni sifarişdə eyni məhsulun bir neçə sətri HƏMİŞƏ səhv deyil. 5 196 halda eyni məhsul eyni sifarişdə fərqli miqdar/qiymətlə görünür, bu da sistemin bir 
-- məhsulu bir neçə sətrə yaza bildiyini göstərir. Bu sətirlər saxlanılır.

-- Mətn problemləri: Description-da ardıcıl boşluqlar, əvvəl/sonda boşluq, kiçik-böyük hərf qarışıqlığı
SELECT SUM(Description LIKE '%  %')  AS ardicil_bosluq,
       SUM(Description <> trim(Description)) AS evvel_sonda_bosluq,
       SUM(Description <> ltrim(Description)) AS evvelde_bosluq,
       SUM(Description <> rtrim(Description)) AS sonda_bosluq
FROM raw_transactions;

-- Hissə 4: Tarixin Çevrilməsi (Çətin Hissə)
-- tarixin "ay/gün/il saat:dəqiqə" formatından "YYYY-MM-DD HH:MM" formatına çevrilməsi

WITH addim1 AS ( 
    SELECT rowid AS rid,
           InvoiceDate AS orijinal,
           substr(InvoiceDate, 1, instr(InvoiceDate, '/') - 1) AS ay,
           substr(InvoiceDate, instr(InvoiceDate, '/') + 1)    AS qaliq1
    FROM raw_transactions
),
addim2 AS ( 
    SELECT rid, orijinal, ay,
           substr(qaliq1, 1, instr(qaliq1, '/') - 1) AS gun,
           substr(qaliq1, instr(qaliq1, '/') + 1)    AS qaliq2
    FROM addim1
),
addim3 AS ( 
    SELECT rid, orijinal, ay, gun,
           substr(qaliq2, 1, 4) AS il,
           substr(qaliq2, 6)    AS vaxt
    FROM addim2
),
addim4 AS ( 
    SELECT rid, orijinal, ay, gun, il,
           substr(vaxt, 1, instr(vaxt, ':') - 1) AS saat,
           substr(vaxt, instr(vaxt, ':') + 1)    AS deqiqe
    FROM addim3
)
SELECT rid, orijinal, ay, gun, il, saat, deqiqe,
       il || '-' || substr('0' || ay, -2) || '-' || substr('0' || gun, -2)
          || ' ' || substr('0' || saat, -2) || ':' || deqiqe AS standart_tarix
FROM addim4
LIMIT 20;

-- Hissə 5: Təmiz Cədvəllərin Yaradılması

DROP TABLE IF EXISTS stg_classified;

CREATE TABLE stg_classified AS
WITH addim1 AS (
    SELECT rowid AS RawRowId, *,
           substr(InvoiceDate, 1, instr(InvoiceDate, '/') - 1) AS ay,
           substr(InvoiceDate, instr(InvoiceDate, '/') + 1) AS qaliq1
    FROM raw_transactions
),
addim2 AS (
    SELECT *, substr(qaliq1, 1, instr(qaliq1, '/') - 1) AS gun,
              substr(qaliq1, instr(qaliq1, '/') + 1) AS qaliq2
    FROM addim1
),
addim3 AS (
    SELECT *, substr(qaliq2, 1, 4) AS il,
              substr(qaliq2, 6)    AS vaxt
    FROM addim2
),
addim4 AS (
    SELECT *, substr(vaxt, 1, instr(vaxt, ':') - 1) AS saat,
              substr(vaxt, instr(vaxt, ':') + 1) AS deqiqe
    FROM addim3
),
ilk_nusxeler AS (
    SELECT MIN(rowid) AS RawRowId
    FROM raw_transactions
    GROUP BY InvoiceNo, StockCode, Description, Quantity,
             InvoiceDate, UnitPrice, CustomerID, Country
)
SELECT RawRowId, InvoiceNo, StockCode, Description, Quantity,
       InvoiceDate, UnitPrice, CustomerID, Country,
       il || '-' || substr('0' || ay, -2) || '-' || substr('0' || gun, -2)
          || ' ' || substr('0' || saat, -2) || ':' || deqiqe AS InvoiceDateStd,
       CASE
           WHEN substr(InvoiceNo, 1, 1) = 'C' THEN 'return'
           WHEN StockCode IN ('POST', 'DOT', 'C2', 'M', 'm', 'D', 'S',
                              'BANK CHARGES', 'AMAZONFEE', 'CRUK', 'B')
             OR StockCode GLOB 'gift_0001_*' THEN 'xidmət kodu'
           WHEN CAST(Quantity AS INTEGER) < 0 THEN 'anbar düzəlişi'
           WHEN CAST(UnitPrice AS REAL) <= 0  THEN 'sıfır və ya mənfi qiymət'
           WHEN RawRowId NOT IN (SELECT RawRowId FROM ilk_nusxeler) THEN 'tam dublikat'
           ELSE 'clean'
       END AS Kateqoriya
FROM addim4;

-- Kateqoriyalar üzrə bölgü
SELECT Kateqoriya, COUNT(*) AS setir_sayi
FROM stg_classified
GROUP BY Kateqoriya
ORDER BY setir_sayi DESC;

DROP TABLE IF EXISTS clean_sales;

-- clean_sales: analiz üçün hazır sətirlər
CREATE TABLE clean_sales (
    RawRowId     INTEGER,
    InvoiceNo    TEXT,
    StockCode    TEXT,
    Description  TEXT,
    Quantity     INTEGER,
    InvoiceDate  TEXT,
    UnitPrice    REAL,
    CustomerID   TEXT,
    Country      TEXT,
    TotalPrice   REAL,
    InvoiceYear  INTEGER,
    InvoiceMonth INTEGER,
    DayOfWeek    TEXT
);

INSERT INTO clean_sales
SELECT RawRowId,
       InvoiceNo,
       upper(trim(StockCode)),
       upper(trim(replace(replace(Description, '  ', ' '), '  ', ' '))),
       CAST(Quantity AS INTEGER),
       InvoiceDateStd,
       CAST(UnitPrice AS REAL),
       CASE WHEN CustomerID IS NULL OR trim(CustomerID) = '' THEN 'GUEST'
            ELSE CustomerID END,
       trim(Country),
       ROUND(CAST(Quantity AS INTEGER) * CAST(UnitPrice AS REAL), 2),
       CAST(strftime('%Y', InvoiceDateStd) AS INTEGER),
       CAST(strftime('%m', InvoiceDateStd) AS INTEGER),
       CASE strftime('%w', InvoiceDateStd)
           WHEN '0' THEN 'Sunday'    WHEN '1' THEN 'Monday'   WHEN '2' THEN 'Tuesday'
           WHEN '3' THEN 'Wednesday' WHEN '4' THEN 'Thursday' WHEN '5' THEN 'Friday'
           WHEN '6' THEN 'Saturday'
       END
FROM stg_classified
WHERE Kateqoriya = 'clean';

-- clean_sales yoxlaması
SELECT * FROM clean_sales LIMIT 5;
SELECT COUNT(*) FROM clean_sales;

DROP TABLE IF EXISTS returns;

-- returns: ləğv və iadə sətirləri
CREATE TABLE returns (
    RawRowId    INTEGER,
    InvoiceNo   TEXT,
    StockCode   TEXT,
    Description TEXT,
    Quantity    INTEGER,
    InvoiceDate TEXT,
    UnitPrice   REAL,
    CustomerID  TEXT,
    Country     TEXT,
    TotalPrice  REAL
);

INSERT INTO returns
SELECT RawRowId, InvoiceNo, StockCode, Description,
       CAST(Quantity AS INTEGER),
       InvoiceDateStd,
       CAST(UnitPrice AS REAL),
       CustomerID, Country,
       ROUND(CAST(Quantity AS INTEGER) * CAST(UnitPrice AS REAL), 2)
FROM stg_classified
WHERE Kateqoriya = 'return';

-- excluded_rows

DROP TABLE IF EXISTS excluded_rows;

CREATE TABLE excluded_rows (
    RawRowId      INTEGER,
    InvoiceNo     TEXT,
    StockCode     TEXT,
    Description   TEXT,
    Quantity      TEXT,
    InvoiceDate   TEXT,
    UnitPrice     TEXT,
    CustomerID    TEXT,
    Country       TEXT,
    ExcludeReason TEXT
);

INSERT INTO excluded_rows
SELECT RawRowId, InvoiceNo, StockCode, Description, Quantity,
       InvoiceDate, UnitPrice, CustomerID, Country,
       Kateqoriya
FROM stg_classified
WHERE Kateqoriya NOT IN ('clean', 'return');

-- excluded_rows: səbəblər üzrə bölgü
SELECT ExcludeReason, COUNT(*) AS setir_sayi
FROM excluded_rows
GROUP BY ExcludeReason
ORDER BY setir_sayi DESC;

-- Hissə 6: Uzlaşdırma (Reconciliation)
-- Sətir saylarının uzlaşdırılması: xam = təmiz + iadə + kənarlaşdırılmış
SELECT xam, temiz, iade, kenar,
       temiz + iade + kenar         AS cem,
       xam - (temiz + iade + kenar) AS ferq
FROM (
    SELECT (SELECT COUNT(*) FROM raw_transactions) AS xam,
           (SELECT COUNT(*) FROM clean_sales)      AS temiz,
           (SELECT COUNT(*) FROM returns)          AS iade,
           (SELECT COUNT(*) FROM excluded_rows)    AS kenar
);

-- Sətir səviyyəsində uzlaşdırma
WITH hamisi AS (
    SELECT RawRowId FROM clean_sales
    UNION ALL
    SELECT RawRowId FROM returns
    UNION ALL
    SELECT RawRowId FROM excluded_rows
)
SELECT
    (SELECT COUNT(*) FROM (
        SELECT RawRowId FROM hamisi
        GROUP BY RawRowId
        HAVING COUNT(*) > 1
    )) AS bir_neche_cedvelde,
    (SELECT COUNT(*) FROM raw_transactions r
     WHERE r.rowid NOT IN (SELECT RawRowId FROM hamisi)) AS itmis_setir;
	 
-- clean_sales yoxlaması
SELECT SUM(Quantity < 0)AS menfi_miqdar,
       SUM(UnitPrice <= 0)AS sifir_menfi_qiymet,
       SUM(substr(InvoiceNo, 1, 1) = 'C')AS c_sifaris,
       SUM(CustomerID IS NULL OR CustomerID = '') AS bos_musteri,
       SUM(Description = '')AS bos_tesvir,
       SUM(InvoiceYear IS NULL) AS tanimayan_tarix
FROM clean_sales;

-- am və təmiz datanın ümumi gəliri
SELECT ROUND((SELECT SUM(CAST(Quantity AS INTEGER) * CAST(UnitPrice AS REAL))
              FROM raw_transactions), 2) AS xam_gelir,
       ROUND((SELECT SUM(TotalPrice) FROM clean_sales), 2) AS temiz_gelir;

-- Gəlir fərqinin kateqoriyalar üzrə izahı
SELECT Kateqoriya,
       COUNT(*) AS setir_sayi,
       ROUND(SUM(CAST(Quantity AS INTEGER) * CAST(UnitPrice AS REAL)), 2) AS gelir
FROM stg_classified
GROUP BY Kateqoriya
ORDER BY gelir DESC;

-- Xalis satış = ümumi satış + iadələr
SELECT ROUND((SELECT SUM(TotalPrice) FROM clean_sales)
           + (SELECT SUM(TotalPrice) FROM returns), 2) AS xalis_satis;
		   
-- DA-007-ni (Python ilə təmizləmə) etmisənsə, orada alınan sətir sayı ilə bu tapşırıqdakı clean_sales sətir sayını müqayisə et. 
-- Fərq varsa niyə olduğunu izah et (fərqli qərarlar, fərqli dublikat qaydası və s.) bu hissə məndə olmadığı üçün icra edə bilmədim

-- Hissə 7: Analitiklər üçün View və Indeks
-- Aylıq gəlir və sifariş sayı (clean_sales üzərində, ümumi satış)
DROP VIEW IF EXISTS monthly_revenue;

CREATE VIEW monthly_revenue AS
SELECT InvoiceYear AS il,
       InvoiceMonth AS ay,
       ROUND(SUM(TotalPrice), 2) AS gelir,
       COUNT(DISTINCT InvoiceNo) AS sifaris_sayi
FROM clean_sales
GROUP BY InvoiceYear, InvoiceMonth;

SELECT * FROM monthly_revenue ORDER BY il, ay;

-- ölkələr üzrə gəlir və müştəri sayı
DROP VIEW IF EXISTS country_summary;

CREATE VIEW country_summary AS
SELECT Country AS olke,
       ROUND(SUM(TotalPrice), 2) AS gelir,
       COUNT(DISTINCT CASE WHEN CustomerID <> 'GUEST' THEN CustomerID END) AS musteri_sayi,
       SUM(CustomerID = 'GUEST')AS guest_setir_sayi
FROM clean_sales
GROUP BY Country;

SELECT * FROM country_summary ORDER BY gelir DESC;