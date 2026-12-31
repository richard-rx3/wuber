-- SPDX-License-Identifier: GPL-3.0-only
-- RX3. Small, exact-match label set adapted from 4.3.0 Locales.
-- Unknown keys (including longer help text) retain their English wording.
local _, W = ...
W.Module("RX3.Labels", {})
local client = type(GetLocale) == "function" and GetLocale() or "enUS"
local column = ({deDE=1, esES=2, esMX=2, frFR=3, ptBR=4, ruRU=5, koKR=6, zhCN=7, zhTW=8})[client]
local labels = {}
function W.L(text) return labels[text] or text end
if not column then return end

if client == "ruRU" then
    W.LocaleFont = "Fonts\\ARIALN.TTF"
elseif client == "koKR" or client == "zhCN" or client == "zhTW" then
    W.LocaleFont = type(STANDARD_TEXT_FONT) == "string" and STANDARD_TEXT_FONT
        or (client == "koKR" and "Fonts\\2002.TTF" or "Fonts\\ARKai_T.ttf")
end

-- German, Spanish, French, Portuguese, Russian, Korean, Chinese (simplified, traditional).
-- Retain only the active translation. esMX differences are below the shared rows.
local function add(key, ...)
    labels[key] = select(column, ...)
end
add("Ride", "Fahrt", "Viaje", "Course", "Corrida", "Поездка", "탑승", "叫车", "叫車")
add("Drive", "Fahren", "Conducir", "Conduire", "Dirigir", "Вождение", "운행", "驾驶", "駕駛")
add("Drivers", "Fahrer", "Choferes", "Chauffeurs", "Motoristas", "Водители", "기사", "司机", "司機")
add("Book", "Buchen", "Reservar", "Réserver", "Reservar", "Заказать", "예약", "预约", "預約")
add("Busy", "Besetzt", "Ocupado", "Occupé", "Ocupado", "Занят", "이용 중", "忙碌", "忙碌")
add("Simulated drivers", "Simulierte Fahrer", "Choferes simulados", "Chauffeurs simulés", "Motoristas simulados", "Виртуальные водители", "모의 기사", "模拟司机", "模擬司機")
add("All places", "Alle Orte", "Lugares", "Tous les lieux", "Locais", "Все места", "모든 장소", "全部地点", "所有地點")
add("Test together", "Zusammen testen", "Probar juntos", "Tester ensemble", "Testar juntos", "Совместный тест", "함께 테스트", "一起测试", "一起測試")
add("Select plan", "Testplan markieren", "Seleccionar plan", "Sélectionner le plan", "Selecionar plano", "Выделить план", "계획 선택", "选中计划", "選取計畫")
add("Select recap", "Ergebnis markieren", "Seleccionar resumen", "Sélectionner le bilan", "Selecionar resumo", "Выделить итог", "결과 선택", "选中结果", "選取結果")
add("Back to drivers", "Zurück zu Fahrern", "Volver a choferes", "Retour aux chauffeurs", "Voltar aos motoristas", "К водителям", "기사 목록으로", "返回司机列表", "返回司機清單")
add("Requested", "Angefragt", "Solicitado", "Demandé", "Solicitado", "Запрошено", "요청됨", "已请求", "已請求")
add("Accepted", "Angenommen", "Aceptado", "Accepté", "Aceito", "Принято", "수락됨", "已接受", "已接受")
add("Replied", "Beantwortet", "Respondido", "Répondu", "Respondido", "Ответ дан", "답장함", "已回复", "已回覆")
add("Ready", "Bereit", "Listo", "Prêt", "Pronto", "Готово", "준비 완료", "就绪", "就緒")
add("Complete", "Fertig", "Completo", "Terminé", "Concluído", "Завершено", "완료", "完成", "完成")
add("Trips", "Fahrten", "Trayectos", "Trajets", "Viagens", "История", "이동 기록", "行程记录", "旅程")
add("Studio", "Studio", "Estudio", "Studio", "Estúdio", "Студия", "스튜디오", "工作室", "工作室")
add("Practice", "Üben", "Práctica", "Exercice", "Treino", "Практика", "연습", "练习", "練習")
add("Map", "Karte", "Mapa", "Carte", "Mapa", "Карта", "지도", "地图", "地圖")
add("Search", "Suchen", "Buscar", "Chercher", "Pesquisar", "Поиск", "검색", "搜索", "搜尋")
add("Next", "Weiter", "Siguiente", "Suivant", "Próximo", "Далее", "다음", "下一个", "下一個")
add("Previous", "Zurück", "Anterior", "Précédent", "Anterior", "Назад", "이전", "上一个", "上一個")
add("Favourites", "Favoriten", "Favoritos", "Favoris", "Favoritos", "Избранное", "즐겨찾기", "收藏", "收藏")
add("Save", "Speichern", "Guardar", "Enregistrer", "Salvar", "Сохранить", "저장", "保存", "儲存")
add("Remove", "Entfernen", "Quitar", "Retirer", "Remover", "Удалить", "제거", "移除", "移除")
add("Add trip", "Fahrt erfassen", "Añadir viaje", "Ajouter trajet", "Nova viagem", "Добавить рейс", "기록 추가", "添加行程", "新增行程")
add("Clear", "Leeren", "Borrar", "Effacer", "Limpar", "Очистить", "지우기", "清除", "清除")
add("Cancel", "Abbrechen", "Cancelar", "Annuler", "Cancelar", "Отмена", "취소", "取消", "取消")
add("Confirm", "Bestätigen", "Confirmar", "Confirmer", "Confirmar", "Подтвердить", "확인", "确认", "確認")
add("My location", "Standort", "Mi ubicación", "Ma position", "Meu local", "Моё место", "내 위치", "我的位置", "我的位置")

add("Water", "Wasser", "Agua", "Eau", "Água", "Вода", "물", "水", "水")
add("Food", "Essen", "Comida", "Nourriture", "Comida", "Еда", "음식", "食物", "食物")
add("Summon", "Beschwören", "Invocar", "Invocation", "Evocar", "Призыв", "소환", "召唤", "召喚")
add("Options", "Optionen", "Opciones", "Options", "Opções", "Параметры", "옵션", "选项", "選項")

add("Review", "Prüfen", "Revisar", "Vérifier", "Revisar", "Проверить", "검토", "核对", "檢查")
add("Start", "Start", "Iniciar", "Lancer", "Iniciar", "Начать", "시작", "开始", "開始")
add("Back", "Zurück", "Atrás", "Retour", "Voltar", "Назад", "뒤로", "返回", "返回")
add("Close", "Schließen", "Cerrar", "Fermer", "Fechar", "Закрыть", "닫기", "关闭", "關閉")
add("Accept", "Annehmen", "Aceptar", "Accepter", "Aceitar", "Принять", "수락", "接受", "接受")
add("Skip", "Überspringen", "Omitir", "Passer", "Pular", "Пропустить", "건너뛰기", "跳过", "略過")
add("Help", "Hilfe", "Ayuda", "Aide", "Ajuda", "Помощь", "도움말", "帮助", "說明")
add("Save theme", "Stil speichern", "Guardar tema", "Sauver thème", "Salvar tema", "Сохранить тему", "테마 저장", "保存主题", "儲存主題")
add("Apply", "Anwenden", "Aplicar", "Appliquer", "Aplicar", "Применить", "적용", "应用", "套用")
add("Import", "Importieren", "Importar", "Importer", "Importar", "Импорт", "가져오기", "导入", "匯入")
add("Export", "Exportieren", "Exportar", "Exporter", "Exportar", "Экспорт", "내보내기", "导出", "匯出")
add("Choose a destination", "Ziel wählen", "Elige un destino", "Choisir une destination", "Escolha um destino", "Куда едем?", "목적지 선택", "选择目的地", "選擇目的地")

add("Trip history", "Fahrtenbuch", "Historial de viajes", "Historique des trajets", "Histórico de viagens", "История поездок", "이동 기록", "历史行程", "行程紀錄")
add("Driver checklist", "Fahrer-Checkliste", "Lista del conductor", "Liste du conducteur", "Lista do motorista", "Проверки водителя", "운행 전 확인", "司机检查清单", "司機檢查清單")
add("Theme Studio", "Designstudio", "Estudio de temas", "Studio de thèmes", "Estúdio de temas", "Студия тем", "테마 스튜디오", "主题工作室", "主題工作室")

add("Private  /  No addon messages", "Privat  /  Keine Addon-Nachrichten", "Privado  /  Sin mensajes del addon", "Privé  /  Aucun message d’addon", "Privado  /  Sem mensagens do addon", "Локально  /  Без сообщений аддона", "비공개  /  애드온 메시지 없음", "私密  /  不发送插件消息", "私人  /  不傳送插件訊息")

-- The six-stage offline lesson. Short controls must fit even in the split footer.
add("PRACTICE", "ÜBUNG", "PRÁCTICA", "EXERCICE", "TREINO", "ПРАКТИКА", "연습", "练习", "練習")
add("LOCAL ONLY", "LOKAL", "LOCAL", "LOCAL", "LOCAL", "ЛОКАЛЬНО", "로컬 전용", "仅本地", "僅限本機")
add("0 requests", "0 Anfragen", "0 solicitudes", "0 demande", "0 pedidos", "0 заявок", "요청 0건", "0 次请求", "0 次請求")
add("1 simulated request", "1 Testanfrage", "1 prueba", "1 essai", "1 teste", "1 тестовая заявка", "모의 요청 1건", "1 次模拟请求", "1 次模擬請求")
add("Choose a landing", "Ankunftsort wählen", "Elige un destino", "Choisir le point d’arrivée", "Escolha o destino", "Выберите место", "도착지 선택", "选择落点", "選擇落點")
add("Ready for pickup?", "Bereit zur Abholung?", "¿Todo listo?", "Prêt à partir ?", "Tudo pronto?", "Всё готово?", "준비되셨나요?", "准备好了吗？", "準備好了嗎？")
add("Request sent", "Anfrage gesendet", "Solicitud enviada", "Demande envoyée", "Pedido enviado", "Заявка отправлена", "요청 전송 완료", "请求已发送", "已送出請求")
add("Driver on the way", "Fahrer unterwegs", "Conductor en camino", "Conducteur en route", "Motorista a caminho", "Водитель в пути", "이동 중", "司机正在路上", "司機正在路上")
add("Check the summon", "Beschwörung prüfen", "Revisa la invocación", "Vérifier l’invocation", "Confira a evocação", "Проверьте призыв", "소환 확인", "核对召唤", "檢查召喚")
add("Enter the fare", "Betrag eingeben", "Introduce el precio", "Saisir le montant", "Digite o valor", "Введите сумму", "요금 입력", "输入金额", "輸入金額")
add("Practice complete", "Übung beendet", "Práctica completada", "Exercice terminé", "Treino concluído", "Практика завершена", "연습 완료", "练习完成", "練習完成")
add("Invite declined", "Einladung abgelehnt", "Invitación rechazada", "Invitation refusée", "Convite recusado", "Приглашение отклонено", "초대 거절", "已拒绝邀请", "已拒絕邀請")
add("Summon declined", "Beschwörung abgelehnt", "Invocación rechazada", "Invocation refusée", "Evocação recusada", "Призыв отклонён", "소환 거절", "已拒绝召唤", "已拒絕召喚")
add("Done", "Fertig", "Hecho", "Terminé", "Pronto", "Готово", "완료", "完成", "完成")
add("Restart", "Neustart", "Reiniciar", "Recommencer", "Reiniciar", "Сначала", "다시 시작", "重新开始", "重新開始")
add("Leave practice", "Übung verlassen", "Salir de la práctica", "Quitter l’exercice", "Sair do treino", "Завершить практику", "연습 종료", "退出练习", "離開練習")
add("Summon me", "Beschwöre mich", "Invócame", "Invoquez-moi", "Evoque-me", "Призвать меня", "소환 요청", "召唤我", "召喚我")
add("Confirm pickup", "Abholung bestätigen", "Confirmar recogida", "Confirmer le départ", "Confirmar viagem", "Подтвердить вызов", "요청 확인", "确认接送", "確認接送")
add("Accept invite", "Einladung annehmen", "Aceptar invitación", "Accepter l’invitation", "Aceitar convite", "Принять приглашение", "초대 수락", "接受邀请", "接受邀請")
add("Decline invite", "Einladung ablehnen", "Rechazar invitación", "Refuser l’invitation", "Recusar convite", "Отклонить приглашение", "초대 거절", "拒绝邀请", "拒絕邀請")
add("Skip flight", "Flug überspringen", "Saltar vuelo", "Passer le vol", "Pular voo", "Пропустить полёт", "비행 건너뛰기", "跳过飞行", "跳過飛行")
add("Pause flight", "Flug pausieren", "Pausar vuelo", "Suspendre le vol", "Pausar voo", "Приостановить полёт", "비행 일시 정지", "暂停飞行", "暫停飛行")
add("Resume flight", "Flug fortsetzen", "Reanudar vuelo", "Reprendre le vol", "Retomar voo", "Продолжить полёт", "비행 계속", "继续飞行", "繼續飛行")
add("Accept summon", "Beschwörung annehmen", "Aceptar invocación", "Accepter l’invocation", "Aceitar evocação", "Принять призыв", "소환 수락", "接受召唤", "接受召喚")
add("Decline", "Ablehnen", "Rechazar", "Refuser", "Recusar", "Отклонить", "거절", "拒绝", "拒絕")
add("Practice gold", "Übungsgold", "Oro de prueba", "Or fictif", "Ouro fictício", "Учебное золото", "연습용 골드", "练习金币", "練習金幣")
add("Check practice trade", "Testhandel prüfen", "Revisar intercambio de prueba", "Vérifier l’échange fictif", "Revisar troca simulada", "Проверить учебный обмен", "모의 거래 확인", "核对模拟交易", "檢查模擬交易")
add("Clear amount", "Betrag löschen", "Borrar importe", "Effacer le montant", "Limpar valor", "Очистить сумму", "금액 지우기", "清除金额", "清除金額")
add("Try again", "Erneut versuchen", "Reintentar", "Réessayer", "Tentar de novo", "Попробовать снова", "다시 시도", "重试", "重試")
add("Untimed   ·   Use 30s timer", "Ohne Zeitlimit   ·   30 s aktivieren", "Sin límite   ·   Activar 30 s", "Sans limite   ·   Activer les 30 s", "Sem limite   ·   Ativar 30 s", "Без таймера   ·   Включить 30 с", "시간제한 없음   ·   30초 설정", "不限时   ·   启用 30 秒计时", "不限時   ·   啟用 30 秒計時")
add("30s review   ·   Turn timer off", "30 s zum Prüfen   ·   Timer aus", "Revisión de 30 s   ·   Desactivar", "Vérification de 30 s   ·   Désactiver", "Revisão de 30 s   ·   Desativar", "Проверка 30 с   ·   Выключить таймер", "검토 30초   ·   시간제한 끄기", "核对 30 秒   ·   关闭计时", "檢查 30 秒   ·   關閉計時")
if client == "esMX" then
    labels.Trips, labels.Done = "Viajes", "Listo"
    labels["Add trip"] = "Agregar viaje"
end
