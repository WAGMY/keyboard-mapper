// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

struct AppKeyboardMappingStrings {
    let title: String
    let description: String
    let enabled: String
    let applications: String
    let addApplication: String
    let empty: String
    let applicationEnabled: String
    let mappings: String
    let addMapping: String
    let source: String
    let target: String
    let remove: String
    let swap: String
    let keyHint: String
    let active: String
    let failed: String
    let secureInput: String
}

extension AppKeyboardMappingStrings {
    static func localized(_ language: String) -> AppKeyboardMappingStrings {
        switch language {
        case "en-US":
            return AppKeyboardMappingStrings(
                title: "App Keyboard Mapping", description: "Remap keys only while the selected app is in front.",
                enabled: "Enable app keyboard mapping", applications: "Applications", addApplication: "Add Application…",
                empty: "Choose an application, then add the key mappings you want to use in it.",
                applicationEnabled: "Enable for this application", mappings: "Key Mappings", addMapping: "Add Mapping",
                source: "From key", target: "To key", remove: "Remove", swap: "Swap Control ↔ Command",
                keyHint: "Modifier keys map to modifiers on both sides of the keyboard; other keys map to other keys. Each source is used once. Rules apply together, without chaining. Caps Lock and media keys are not supported.",
                active: "Ready: mappings apply when a configured application is in front.",
                failed: "Keyboard mapping could not start. Check Accessibility permission, then turn it off and on again.",
                secureInput: "Paused while macOS Secure Input is active.")
        case "zh-Hans":
            return AppKeyboardMappingStrings(
                title: "应用键盘映射", description: "仅在指定应用位于前台时，使用为它设置的按键映射。",
                enabled: "启用应用键盘映射", applications: "应用", addApplication: "添加应用…",
                empty: "选择一个应用，再添加你希望在其中使用的按键映射。",
                applicationEnabled: "对此应用启用", mappings: "按键映射", addMapping: "添加映射",
                source: "原按键", target: "映射为", remove: "移除", swap: "互换 Control ↔ Command",
                keyHint: "修饰键可映射为其他修饰键，左右两侧均生效；普通按键可映射为其他普通按键。每个原按键只能配置一次，多条规则同时生效，不会连锁转换。暂不支持 Caps Lock 和媒体键。",
                active: "已就绪，切换到已配置的应用时生效。",
                failed: "无法启动键盘映射。请检查辅助功能权限，然后重新启用。",
                secureInput: "macOS 安全输入开启时，映射暂停。")
        case "zh-TW", "zh-HK":
            return AppKeyboardMappingStrings(
                title: "應用程式鍵盤映射", description: "僅在指定應用程式位於前景時，使用為它設定的按鍵映射。",
                enabled: "啟用應用程式鍵盤映射", applications: "應用程式", addApplication: "加入應用程式…",
                empty: "選擇應用程式，再加入你希望在其中使用的按鍵映射。",
                applicationEnabled: "對此應用程式啟用", mappings: "按鍵映射", addMapping: "加入映射",
                source: "原按鍵", target: "映射為", remove: "移除", swap: "互換 Control ↔ Command",
                keyHint: "修飾鍵可映射為其他修飾鍵，左右兩側均生效；一般按鍵可映射為其他一般按鍵。每個原按鍵只能設定一次，多條規則同時生效，不會連鎖轉換。暫不支援 Caps Lock 和媒體鍵。",
                active: "已就緒，切換至已設定的應用程式時生效。",
                failed: "無法啟動鍵盤映射。請檢查輔助使用權限，然後重新啟用。",
                secureInput: "macOS 安全輸入啟用時，映射會暫停。")
        case "ja":
            return AppKeyboardMappingStrings(
                title: "アプリ別キー割り当て", description: "指定したアプリが最前面にある間だけ、キーの割り当てを変更します。",
                enabled: "アプリ別キー割り当てを有効にする", applications: "アプリ", addApplication: "アプリを追加…",
                empty: "アプリを選択し、そのアプリで使用するキーの割り当てを追加してください。",
                applicationEnabled: "このアプリで有効にする", mappings: "キーの割り当て", addMapping: "割り当てを追加",
                source: "元のキー", target: "割り当て先", remove: "削除", swap: "Control ↔ Command を入れ替える",
                keyHint: "修飾キーは左右とも別の修飾キーに、通常のキーは別の通常キーに割り当てます。元のキーは一度だけ指定でき、ルールは連鎖せず同時に適用されます。Caps Lock、メディアキーには対応していません。",
                active: "準備完了: 設定したアプリが最前面になると適用されます。",
                failed: "キー割り当てを開始できません。アクセシビリティ権限を確認し、再度有効にしてください。",
                secureInput: "macOS のセキュア入力中は一時停止します。")
        case "ko":
            return AppKeyboardMappingStrings(
                title: "앱별 키 매핑", description: "선택한 앱이 맨 앞에 있을 때만 키 매핑을 적용합니다.",
                enabled: "앱별 키 매핑 활성화", applications: "앱", addApplication: "앱 추가…",
                empty: "앱을 선택하고 해당 앱에서 사용할 키 매핑을 추가하세요.",
                applicationEnabled: "이 앱에서 활성화", mappings: "키 매핑", addMapping: "매핑 추가",
                source: "원래 키", target: "대상 키", remove: "제거", swap: "Control ↔ Command 교환",
                keyHint: "보조 키는 양쪽 모두 다른 보조 키로, 일반 키는 다른 일반 키로 매핑합니다. 원래 키는 한 번만 지정하며 규칙은 연쇄 변환 없이 동시에 적용됩니다. Caps Lock, 미디어 키는 지원하지 않습니다.",
                active: "준비됨: 설정한 앱이 맨 앞에 있을 때 적용됩니다.",
                failed: "키 매핑을 시작할 수 없습니다. 손쉬운 사용 권한을 확인한 후 다시 활성화하세요.",
                secureInput: "macOS 보안 입력 중에는 일시 정지됩니다.")
        case "de":
            return AppKeyboardMappingStrings(
                title: "App-Tastenbelegung", description: "Tasten nur umbelegen, solange die gewählte App im Vordergrund ist.",
                enabled: "App-Tastenbelegung aktivieren", applications: "Apps", addApplication: "App hinzufügen…",
                empty: "Wähle eine App und füge die gewünschten Tastenbelegungen hinzu.",
                applicationEnabled: "Für diese App aktivieren", mappings: "Tastenbelegungen", addMapping: "Belegung hinzufügen",
                source: "Von Taste", target: "Zu Taste", remove: "Entfernen", swap: "Control ↔ Command tauschen",
                keyHint: "Modifikatortasten werden auf beiden Seiten anderen Modifikatoren zugeordnet, normale Tasten anderen normalen Tasten. Jede Quelltaste darf nur einmal vorkommen. Regeln gelten gleichzeitig, ohne Verkettung. Caps Lock und Medientasten werden nicht unterstützt.",
                active: "Bereit: gilt, sobald eine konfigurierte App im Vordergrund ist.",
                failed: "Tastenbelegung konnte nicht starten. Prüfe die Bedienungshilfen-Berechtigung und aktiviere sie erneut.",
                secureInput: "Während der sicheren Eingabe von macOS pausiert.")
        case "fr":
            return AppKeyboardMappingStrings(
                title: "Touches par application", description: "Réaffectez les touches uniquement lorsque l’application choisie est au premier plan.",
                enabled: "Activer les touches par application", applications: "Applications", addApplication: "Ajouter une application…",
                empty: "Choisissez une application, puis ajoutez les affectations souhaitées.",
                applicationEnabled: "Activer pour cette application", mappings: "Affectations", addMapping: "Ajouter une affectation",
                source: "Touche d’origine", target: "Touche cible", remove: "Supprimer", swap: "Échanger Control ↔ Command",
                keyHint: "Les modificateurs des deux côtés se réaffectent à des modificateurs, les autres touches à d’autres touches. Chaque source est unique. Les règles s’appliquent simultanément, sans cascade. Verr. Maj et les touches multimédias ne sont pas pris en charge.",
                active: "Prêt: s’applique quand une application configurée est au premier plan.",
                failed: "Impossible de démarrer. Vérifiez l’autorisation Accessibilité, puis réactivez la fonction.",
                secureInput: "En pause pendant la saisie sécurisée de macOS.")
        case "es":
            return AppKeyboardMappingStrings(
                title: "Teclas por aplicación", description: "Reasigna teclas solo cuando la aplicación elegida está en primer plano.",
                enabled: "Activar teclas por aplicación", applications: "Aplicaciones", addApplication: "Añadir aplicación…",
                empty: "Elige una aplicación y añade las asignaciones que quieras usar en ella.",
                applicationEnabled: "Activar para esta aplicación", mappings: "Asignaciones de teclas", addMapping: "Añadir asignación",
                source: "Tecla original", target: "Tecla de destino", remove: "Eliminar", swap: "Intercambiar Control ↔ Command",
                keyHint: "Los modificadores de ambos lados se asignan a otros modificadores; las demás teclas, a otras teclas normales. Cada origen se usa una vez. Las reglas se aplican juntas, sin encadenarse. Bloq Mayús y las teclas multimedia no son compatibles.",
                active: "Listo: se aplica cuando una aplicación configurada está en primer plano.",
                failed: "No se pudo iniciar. Comprueba el permiso de Accesibilidad y vuelve a activar la función.",
                secureInput: "En pausa durante la entrada segura de macOS.")
        case "pt-BR":
            return AppKeyboardMappingStrings(
                title: "Teclas por aplicativo", description: "Remapeie teclas somente enquanto o aplicativo escolhido estiver em primeiro plano.",
                enabled: "Ativar teclas por aplicativo", applications: "Aplicativos", addApplication: "Adicionar aplicativo…",
                empty: "Escolha um aplicativo e adicione os mapeamentos desejados.",
                applicationEnabled: "Ativar para este aplicativo", mappings: "Mapeamentos de teclas", addMapping: "Adicionar mapeamento",
                source: "Tecla original", target: "Tecla de destino", remove: "Remover", swap: "Trocar Control ↔ Command",
                keyHint: "Modificadores dos dois lados são mapeados para outros modificadores; teclas comuns para outras teclas comuns. Cada origem é usada uma vez. As regras são aplicadas juntas, sem encadeamento. Caps Lock e teclas de mídia não são compatíveis.",
                active: "Pronto: aplicado quando um aplicativo configurado estiver em primeiro plano.",
                failed: "Não foi possível iniciar. Verifique a permissão de Acessibilidade e ative novamente.",
                secureInput: "Pausado durante a entrada segura do macOS.")
        case "it":
            return AppKeyboardMappingStrings(
                title: "Tasti per applicazione", description: "Riassegna i tasti solo quando l’app scelta è in primo piano.",
                enabled: "Abilita i tasti per applicazione", applications: "Applicazioni", addApplication: "Aggiungi applicazione…",
                empty: "Scegli un’applicazione e aggiungi le assegnazioni desiderate.",
                applicationEnabled: "Abilita per questa applicazione", mappings: "Assegnazioni dei tasti", addMapping: "Aggiungi assegnazione",
                source: "Tasto originale", target: "Tasto di destinazione", remove: "Rimuovi", swap: "Scambia Control ↔ Command",
                keyHint: "I modificatori su entrambi i lati si assegnano ad altri modificatori; i tasti normali ad altri tasti normali. Ogni origine si usa una sola volta. Le regole si applicano insieme, senza concatenarsi. Bloc Maiusc e i tasti multimediali non sono supportati.",
                active: "Pronto: si applica quando un’app configurata è in primo piano.",
                failed: "Impossibile avviare. Controlla il permesso Accessibilità e riattiva la funzione.",
                secureInput: "In pausa durante l’inserimento sicuro di macOS.")
        case "tr":
            return AppKeyboardMappingStrings(
                title: "Uygulamaya Özel Tuş Eşleme", description: "Tuşları yalnızca seçilen uygulama ön plandayken yeniden eşleyin.",
                enabled: "Uygulamaya özel tuş eşlemeyi etkinleştir", applications: "Uygulamalar", addApplication: "Uygulama Ekle…",
                empty: "Bir uygulama seçin ve kullanmak istediğiniz tuş eşlemelerini ekleyin.",
                applicationEnabled: "Bu uygulama için etkinleştir", mappings: "Tuş Eşlemeleri", addMapping: "Eşleme Ekle",
                source: "Kaynak tuş", target: "Hedef tuş", remove: "Kaldır", swap: "Control ↔ Command değiştir",
                keyHint: "Her iki taraftaki değiştiriciler başka değiştiricilere, normal tuşlar başka normal tuşlara eşlenir. Her kaynak bir kez kullanılır. Kurallar zincirleme olmadan birlikte uygulanır. Caps Lock ve medya tuşları desteklenmez.",
                active: "Hazır: yapılandırılmış bir uygulama ön plandayken uygulanır.",
                failed: "Tuş eşleme başlatılamadı. Erişilebilirlik iznini kontrol edip yeniden etkinleştirin.",
                secureInput: "macOS Güvenli Giriş etkinken duraklatıldı.")
        case "ru":
            return AppKeyboardMappingStrings(
                title: "Клавиши для приложений", description: "Переназначайте клавиши только когда выбранное приложение на переднем плане.",
                enabled: "Включить переназначение для приложений", applications: "Приложения", addApplication: "Добавить приложение…",
                empty: "Выберите приложение и добавьте нужные переназначения клавиш.",
                applicationEnabled: "Включить для этого приложения", mappings: "Переназначения клавиш", addMapping: "Добавить переназначение",
                source: "Исходная клавиша", target: "Целевая клавиша", remove: "Удалить", swap: "Поменять Control ↔ Command",
                keyHint: "Модификаторы с обеих сторон заменяются другими модификаторами, обычные клавиши: обычными. Каждая исходная клавиша используется один раз. Правила действуют одновременно, без цепочек. Caps Lock и медиаклавиши не поддерживаются.",
                active: "Готово: применяется, когда настроенное приложение на переднем плане.",
                failed: "Не удалось запустить. Проверьте разрешение универсального доступа и включите снова.",
                secureInput: "Приостановлено на время безопасного ввода macOS.")
        case "uk":
            return AppKeyboardMappingStrings(
                title: "Клавіші для програм", description: "Перепризначайте клавіші лише коли вибрана програма на передньому плані.",
                enabled: "Увімкнути перепризначення для програм", applications: "Програми", addApplication: "Додати програму…",
                empty: "Виберіть програму й додайте потрібні перепризначення клавіш.",
                applicationEnabled: "Увімкнути для цієї програми", mappings: "Перепризначення клавіш", addMapping: "Додати перепризначення",
                source: "Початкова клавіша", target: "Цільова клавіша", remove: "Видалити", swap: "Поміняти Control ↔ Command",
                keyHint: "Модифікатори з обох боків замінюються іншими модифікаторами, звичайні клавіші: звичайними. Кожна початкова клавіша використовується один раз. Правила діють одночасно, без ланцюжків. Caps Lock і медіаклавіші не підтримуються.",
                active: "Готово: застосовується, коли налаштована програма на передньому плані.",
                failed: "Не вдалося запустити. Перевірте дозвіл спеціальних можливостей і ввімкніть знову.",
                secureInput: "Призупинено на час безпечного введення macOS.")
        case "sk":
            return AppKeyboardMappingStrings(
                title: "Klávesy pre aplikácie", description: "Premapujte klávesy iba vtedy, keď je vybraná aplikácia v popredí.",
                enabled: "Zapnúť mapovanie pre aplikácie", applications: "Aplikácie", addApplication: "Pridať aplikáciu…",
                empty: "Vyberte aplikáciu a pridajte požadované mapovania klávesov.",
                applicationEnabled: "Zapnúť pre túto aplikáciu", mappings: "Mapovania klávesov", addMapping: "Pridať mapovanie",
                source: "Pôvodný kláves", target: "Cieľový kláves", remove: "Odstrániť", swap: "Vymeniť Control ↔ Command",
                keyHint: "Modifikátory na oboch stranách sa mapujú na iné modifikátory, bežné klávesy na iné bežné klávesy. Každý zdroj sa používa raz. Pravidlá platia súčasne, bez reťazenia. Caps Lock a mediálne klávesy nie sú podporované.",
                active: "Pripravené: platí, keď je nastavená aplikácia v popredí.",
                failed: "Mapovanie sa nepodarilo spustiť. Skontrolujte povolenie Prístupnosti a funkciu znova zapnite.",
                secureInput: "Pozastavené počas zabezpečeného vstupu macOS.")
        default: return localized("en-US")
        }
    }
}
