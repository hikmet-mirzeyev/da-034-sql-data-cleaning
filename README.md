# SQL ilə veri təmizləmə və keyfiyyət yoxlaması: E-Commerce datası

SQLite və SQL ilə e-commerce datasının təmizlənməsi, hər sətrin taleyinin izlənməsi və keyfiyyət hesabatının hazırlanması (DA-034).

**Müəllif:** Hikmət Mirzəyev
**Data mənbəyi:** [Kaggle: carrie1/ecommerce-data](https://www.kaggle.com/datasets/carrie1/ecommerce-data)


## Nəticə

| Cədvəl | Sətir | Faiz |
|---|---|---|
| `clean_sales` | 522 540 | 96.43% |
| `returns` | 9 288 | 1.71% |
| `excluded_rows` | 10 081 | 1.86% |
| **Cəmi** | **541 909** | **100%** |

Heç bir sətir itməyib: hər xam sətir üç cədvəldən tam birindədir (Hissə 6-da sübut olunur).

## Əsas qərarlar

- **Ləğv/iadələr** ("C" ilə başlayan sifarişlər) ayrı `returns` cədvəlinə atılır.
- **Xidmət kodları, anbar düzəlişləri, sıfır/mənfi qiymət və artıq dublikatlar** silinmir, səbəbi ilə `excluded_rows` cədvəlinə yazılır.
- **Boş `CustomerID`** silinmir, `'GUEST'` etiketi alır (gəlirin ~15%-i).
- **Tarix** `m/d/yyyy h:mm` formatından `YYYY-MM-DD HH:MM` formatına çevrilir.
- **Mətn** təmizlənir: `trim`, `upper`, ardıcıl boşluqların birləşdirilməsi.

## Gəlirə təsir

| | Məbləğ |
|---|---|
| Xam gəlir | 9 747 747.93 |
| Təmiz gəlir (`clean_sales`, ümumi satış) | 10 247 219.32 |
| Xalis satış (təmiz + iadələr) | 9 350 406.83 |

## Layihənin strukturu

| Fayl | Təsvir |
|---|---|
| `data_cleaning.sql` | Bütün sorğular (Hissə 1–7) |
| `keyfiyyet_hesabati.md` | [Keyfiyyət hesabatı](keyfiyyet_hesabati.md) |
| `ecommerce.db` | SQLite bazası (yüklənibsə) |

> `data.csv` (~45 MB) GitHub-a yüklənmir. Yuxarıdakı Kaggle linkindən yükləmək olar.


## Yaradılan obyektlər

- **Cədvəllər:** `stg_classified`, `clean_sales`, `returns`, `excluded_rows`
- **View-lar:** `monthly_revenue`, `country_summary`
- **İndekslər:** `idx_clean_sales_date`, `idx_clean_sales_customer`
