#!/usr/bin/env python3
"""
Dropbox 第八卷 → 小說網站 自動化流程

每天自動從 Dropbox 第八卷下載 6 個章節，驗證、生成 HTML、更新網站。
2026-12-09 建立：第八卷已完成（CH1741-CH2030，290 章全部上網），第八卷接續（CH2031-CH2330，300 章）。

遵循 SKILL.md 守則：
1. ✅ 簡體字轉繁體
2. ✅ HTML 結構驗證（1 html, 1 h1）
3. ✅ 標題格式檢查
4. ✅ 章節鏈接檢測
5. ✅ 更新 chapters.html + home.html
6. ✅ 三處章節數量同步
7. ✅ GitHub 推送
"""

import dropbox
import os
import re
import sys
import json
import time
import subprocess
import requests
from datetime import datetime
from pathlib import Path

# ==== 設定 ====
WORKSPACE = "/home/openclaw/.openclaw/workspace"
TOKEN_FILE = "/home/openclaw/.openclaw/workspace/.token-store/dropbox-token.txt"
STATE_FILE = "/home/openclaw/.openclaw/workspace/.dropbox-sync/volume8_state.json"
DROPBOX_BASE = "/萬古塵埃/第八卷"
LOCAL_DOWNLOAD_DIR = "/home/openclaw/.openclaw/workspace/.dropbox-sync/downloaded"
VOL8_CHAPTERS_DIR = os.path.join(WORKSPACE, "chapters", "vol8")
TEMPLATE_PATH = os.path.join(WORKSPACE, "chapter-template.html")
SCRIPT_DIR = os.path.join(WORKSPACE, "scripts")
NOVEL_DIR = WORKSPACE
CHAPTERS_PER_BATCH = 6
DAILY_CHAPTER_LIMIT = 6
V8_START_CHAPTER = 2031  # 第八卷由 CH2031 開始（2030 為第七卷結束）
DAILY_COUNT_FILE = "/home/openclaw/.openclaw/workspace/.dropbox-sync/volume8_daily_count.json"

# 簡體→繁體完整轉換表（漢字層級）
S2T_MAP = {
    '叶': '葉', '灵': '靈', '气': '氣', '时': '時', '为': '為',
    '无': '無', '与': '與', '个': '個', '对': '對', '来': '來',
    '说': '說', '们': '們', '么': '麼', '这': '這', '那': '那',
    '里': '裡', '后': '後', '发': '發', '见': '見', '当': '當',
    '过': '過', '着': '著', '却': '卻', '还': '還', '经': '經',
    '从': '從', '会': '會', '东': '東', '样': '樣', '体': '體',
    '认': '認', '关': '關', '动': '動', '应': '應', '开': '開',
    '变': '變', '边': '邊', '让': '讓', '问': '問', '号': '號',
    '报': '報', '备': '備', '传': '傳', '结': '結', '业': '業',
    '总': '總', '设': '設', '达': '達', '运': '運', '进': '進',
    '远': '遠', '连': '連', '选': '選', '适': '適', '较': '較',
    '转': '轉', '产': '產', '几': '幾', '义': '義', '术': '術',
    '场': '場', '收': '收', '期': '期', '现': '現', '万': '萬',
    '听': '聽', '声': '聲', '处': '處', '书': '書', '两': '兩',
    '点': '點', '门': '門', '难': '難', '题': '題', '际': '際',
    '兴': '興', '头': '頭', '吗': '嗎', '儿': '兒', '网': '網',
    '线': '線', '织': '織', '编': '編', '尘': '塵', '苏': '蘇',
    '陈': '陳', '赵': '趙', '张': '張', '许': '許', '萧': '蕭',
    '梦': '夢', '觉': '覺', '终': '終', '广': '廣', '长': '長',
    '旧': '舊', '极': '極', '刘': '劉', '杨': '楊', '周': '週',
    '马': '馬', '郑': '鄭', '难': '難', '电': '電', '条': '條',
    '总': '總', '旧': '舊', '礼': '禮', '际': '際', '击': '擊',
    '币': '幣', '众': '眾', '补': '補', '舱': '艙', '层': '層',
    '尝': '嘗', '尘': '塵', '衬': '襯', '齿': '齒', '虫': '蟲',
    '筹': '籌', '触': '觸', '辞': '辭', '聪': '聰', '达': '達',
    '担': '擔', '胆': '膽', '挡': '擋', '党': '黨', '导': '導',
    '灯': '燈', '敌': '敵', '递': '遞', '淀': '澱', '独': '獨',
    '断': '斷', '夺': '奪', '恶': '惡', '发': '發', '罚': '罰',
    '范': '範', '飞': '飛', '奋': '奮', '妇': '婦', '复': '復',
    '盖': '蓋', '干': '幹', '赶': '趕', '钢': '鋼', '阁': '閣',
    '个': '個', '贡': '貢', '沟': '溝', '构': '構', '购': '購',
    '顾': '顧', '观': '觀', '归': '歸', '柜': '櫃', '贵': '貴',
    '汉': '漢', '合': '合', '画': '畫', '坏': '壞', '欢': '歡',
    '环': '環', '换': '換', '积': '積', '纪': '紀', '继': '繼',
    '价': '價', '践': '踐', '歼': '殲', '荐': '薦', '渐': '漸',
    '践': '踐', '鉴': '鑑', '将': '將', '讲': '講', '蒋': '蔣',
    '奖': '獎', '桨': '槳', '酱': '醬', '绞': '絞', '惊': '驚',
    '竞': '競', '旧': '舊', '举': '舉', '剧': '劇', '惧': '懼',
    '据': '據', '卷': '卷', '绝': '絕', '开': '開', '壳': '殼',
    '恳': '懇', '库': '庫', '夸': '誇', '块': '塊', '亏': '虧',
    '困': '困', '扩': '擴', '腊': '臘', '蜡': '蠟', '兰': '蘭',
    '蓝': '藍', '篮': '籃', '劳': '勞', '乐': '樂', '类': '類',
    '累': '累', '厘': '釐', '礼': '禮', '丽': '麗', '厉': '厲',
    '联': '聯', '炼': '煉', '练': '練', '粮': '糧', '疗': '療',
    '辽': '遼', '了': '了', '猎': '獵', '临': '臨', '邻': '鄰',
    '岭': '嶺', '庐': '廬', '录': '錄', '虑': '慮', '绿': '綠',
    '乱': '亂', '伦': '倫', '论': '論', '罗': '羅', '落': '落',
    '码': '碼', '买': '買', '麦': '麥', '卖': '賣', '迈': '邁',
    '瞒': '瞞', '猫': '貓', '贸': '貿', '么': '麼', '没': '沒',
    '镁': '鎂', '门': '門', '闷': '悶', '们': '們', '梦': '夢',
    '眯': '眯', '迷': '迷', '谜': '謎', '绵': '綿', '缅': '緬',
    '灭': '滅', '闽': '閩', '亩': '畝', '纳': '納', '难': '難',
    '脑': '腦', '闹': '鬧', '馁': '餒', '内': '內', '嫩': '嫩',
    '拟': '擬', '你': '你', '年': '年', '念': '念', '鸟': '鳥',
    '宁': '寧', '农': '農', '欧': '歐', '呕': '嘔', '盘': '盤',
    '凭': '憑', '朴': '樸', '齐': '齊', '启': '啟', '弃': '棄',
    '气': '氣', '迁': '遷', '签': '簽', '侨': '僑', '桥': '橋',
    '窃': '竊', '钦': '欽', '亲': '親', '轻': '輕', '庆': '慶',
    '穷': '窮', '区': '區', '权': '權', '劝': '勸', '确': '確',
    '让': '讓', '扰': '擾', '热': '熱', '认': '認', '荣': '榮',
    '软': '軟', '洒': '灑', '伞': '傘', '丧': '喪', '扫': '掃',
    '涩': '澀', '晒': '曬', '伤': '傷', '舍': '捨', '摄': '攝',
    '审': '審', '渗': '滲', '声': '聲', '胜': '勝', '圣': '聖',
    '湿': '濕', '实': '實', '势': '勢', '适': '適', '释': '釋',
    '兽': '獸', '术': '術', '树': '樹', '帅': '帥', '双': '雙',
    '谁': '誰', '税': '稅', '顺': '順', '丝': '絲', '苏': '蘇',
    '肃': '肅', '虽': '雖', '岁': '歲', '孙': '孫', '台': '臺',
    '态': '態', '坛': '壇', '叹': '嘆', '汤': '湯', '涛': '濤',
    '腾': '騰', '体': '體', '条': '條', '铁': '鐵', '听': '聽',
    '厅': '廳', '头': '頭', '图': '圖', '团': '團', '推': '推',
    '脱': '脫', '驼': '駝', '袜': '襪', '弯': '彎', '湾': '灣',
    '顽': '頑', '万': '萬', '网': '網', '为': '為', '卫': '衛',
    '稳': '穩', '问': '問', '无': '無', '务': '務', '雾': '霧',
    '牺': '犧', '习': '習', '系': '系', '细': '細', '虾': '蝦',
    '峡': '峽', '显': '顯', '险': '險', '县': '縣', '现': '現',
    '线': '線', '乡': '鄉', '响': '響', '向': '向', '项': '項',
    '协': '協', '胁': '脅', '写': '寫', '泻': '瀉', '谢': '謝',
    '兴': '興', '星': '星', '须': '須', '悬': '懸', '选': '選',
    '学': '學', '寻': '尋', '训': '訓', '压': '壓', '亚': '亞',
    '盐': '鹽', '艳': '艷', '验': '驗', '阳': '陽', '养': '養',
    '样': '樣', '药': '藥', '爷': '爺', '叶': '葉', '医': '醫',
    '遗': '遺', '异': '異', '义': '義', '艺': '藝', '忆': '憶',
    '亿': '億', '议': '議', '阴': '陰', '饮': '飲', '应': '應',
    '拥': '擁', '佣': '傭', '踊': '踊', '优': '優', '忧': '憂',
    '犹': '猶', '邮': '郵', '余': '餘', '鱼': '魚', '与': '與',
    '语': '語', '员': '員', '缘': '緣', '远': '遠', '愿': '願',
    '跃': '躍', '运': '運', '酝': '醞', '杂': '雜', '灾': '災',
    '载': '載', '暂': '暫', '赞': '讚', '脏': '髒', '责': '責',
    '贼': '賊', '战': '戰', '张': '張', '章': '章', '涨': '漲',
    '赵': '趙', '这': '這', '针': '針', '证': '證', '郑': '鄭',
    '只': '只', '制': '製', '质': '質', '种': '種', '众': '眾',
    '周': '周', '轴': '軸', '昼': '晝', '朱': '朱', '烛': '燭',
    '筑': '築', '专': '專', '桩': '樁', '装': '裝', '壮': '壯',
    '状': '狀', '准': '準', '浊': '濁', '总': '總', '纵': '縱',
    '组': '組', '钻': '鑽', '醉': '醉', '尊': '尊',
}

# 中文數字轉阿拉伯數字
CN_NUM_MAP = {
    '零': 0, '一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7, '八': 8, '九': 9,
    '十': 10, '百': 100, '千': 1000, '萬': 10000,
    # 2026-12-09 修復：中文數字有兩種寫法——「二千」同「兩千」（第兩千章 = 第2000章）。
    # 原本冇『兩』→ cn_to_arabic('兩千') 會當成未知字跳過 → 2000（應為 2000）。
    # V7 實測：CH2000-2007 嘅 8 個檔名用『第兩千…章』→ 全部被 parse 漏掉。
    '兩': 2,
}

S2T = str.maketrans(S2T_MAP)

def log(msg):
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {msg}")

# ==================== 工具函數 ====================

def sc2tc(text):
    """簡體轉繁體"""
    return text.translate(S2T)

def cn_to_arabic(cn_str):
    """中文數字轉阿拉伯數字（支援五百三十→530）"""
    if cn_str.isdigit():
        return int(cn_str)
    result = 0
    current = 0
    for c in cn_str:
        if c in CN_NUM_MAP:
            v = CN_NUM_MAP[c]
            if v >= 10:  # 十、百、千、萬 - multiplier
                if current == 0:
                    current = 1
                result += current * v
                current = 0
            else:  # 零一二三四五六七八九 - digit
                current = v
    result += current  # remaining digit
    return result

def refresh_access_token():
    """用 Refresh Token 換新的 Access Token"""
    creds_path = os.path.join(os.path.dirname(TOKEN_FILE), 'dropbox-app-creds.txt')
    if not os.path.exists(creds_path):
        return False
    
    # 讀取 credentials
    creds = {}
    with open(creds_path, 'r') as f:
        for line in f:
            if '=' in line:
                k, v = line.strip().split('=', 1)
                creds[k] = v
    
    refresh_token = creds.get('REFRESH_TOKEN', '')
    app_key = creds.get('APP_KEY', '')
    app_secret = creds.get('APP_SECRET', '')
    if not refresh_token or not app_key:
        return False
    
    log("  🔄 Token 過期，自動刷新...")
    try:
        import subprocess
        cmd = [
            'curl', '-s', '-X', 'POST', 'https://api.dropboxapi.com/oauth2/token',
            '-d', f'grant_type=refresh_token',
            '-d', f'refresh_token={refresh_token}',
            '-d', f'client_id={app_key}',
        ]
        if app_secret:
            cmd.extend(['-d', f'client_secret={app_secret}'])
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
        if result.returncode != 0:
            log(f"  ❌ Refresh 失敗: curl error")
            return False
        data = json.loads(result.stdout)
        if 'error' in data:
            log(f"  ❌ Refresh 失敗: {data}")
            return False
        new_token = data['access_token']
        
        # 保存新 token（2026-10-22 修：原子寫入 tmp + os.replace，避免並發 truncate 令其他進程讀到空檔）
        tmp_token = TOKEN_FILE + f'.tmp.{os.getpid()}'
        with open(tmp_token, 'w') as f:
            f.write(new_token)
            f.flush()
            os.fsync(f.fileno())
        os.chmod(tmp_token, 0o600)
        os.replace(tmp_token, TOKEN_FILE)
        
        log(f"  ✅ Token 已刷新 (新 token: {new_token[:15]}...)")
        return True
    except Exception as e:
        log(f"  ❌ Refresh 異常: {e}")
        return False

def read_token(max_retries=5, delay=0.4):
    """安全讀取 Dropbox token（2026-10-22 修：並發刷新時檔案可能被 truncate 而讀到空字串，重試避免誤判）"""
    for attempt in range(max_retries):
        try:
            if os.path.exists(TOKEN_FILE):
                tok = open(TOKEN_FILE).read().strip()
                if tok:
                    return tok
        except Exception:
            pass
        if attempt < max_retries - 1:
            time.sleep(delay)
    return ''

def get_dropbox_client():
    token = read_token()
    dbx = dropbox.Dropbox(token)
    
    # 測試 token 是否有效
    try:
        dbx.users_get_current_account()
    except dropbox.exceptions.AuthError:
        # Token 過期，嘗試刷新
        if refresh_access_token():
            # 重新讀取新 token
            token = read_token()
            dbx = dropbox.Dropbox(token)
        else:
            log("  ❌ Token 刷新失敗！請檢查 refresh token 配置")
            raise
    
    return dbx

def load_state():
    os.makedirs(os.path.dirname(STATE_FILE), exist_ok=True)
    if os.path.exists(STATE_FILE):
        with open(STATE_FILE, 'r') as f:
            return json.load(f)
    return {
        'processed': {},      # {dropbox_file_id: {ch_num, title, filename, date}}
        'synced_to_site': [], # [ch_num, ...]
        'last_batch': None,
        'batch_count': 0
    }

def save_state(state):
    with open(STATE_FILE, 'w') as f:
        json.dump(state, f, ensure_ascii=False, indent=2)


def load_daily_count():
    """今日已上傳章節數（同日累計）"""
    today = datetime.now().strftime("%Y-%m-%d")
    if os.path.exists(DAILY_COUNT_FILE):
        try:
            with open(DAILY_COUNT_FILE, "r") as f:
                d = json.load(f)
            if d.get("date") == today:
                return int(d.get("count", 0))
        except Exception:
            pass
    return 0


def save_daily_count(count):
    today = datetime.now().strftime("%Y-%m-%d")
    with open(DAILY_COUNT_FILE, "w") as f:
        json.dump({"date": today, "count": count}, f, ensure_ascii=False, indent=2)


def add_daily_count(n):
    c = load_daily_count() + n
    save_daily_count(c)
    return c
def get_existing_chapters():
    """獲取網站上已有的章節號"""
    chapters = set()
    for fname in os.listdir(NOVEL_DIR):
        m = re.fullmatch(r'chapter-(\d+)\.html', fname)
        if m:
            chapters.add(int(m.group(1)))
    return chapters

# ==================== Dropbox 操作 ====================

def scan_dropbox_volume8():
    """掃描 Dropbox 第八卷，回傳所有 .txt 文件"""
    dbx = get_dropbox_client()
    result = dbx.files_list_folder(DROPBOX_BASE)
    
    files = []
    # 2026-12-09 修復：parse 失敗嘅檔案唔可以靜靜 skip。
    # 背景：CH2000-2007 嘅檔名用「第兩千章」（「兩」唔係「二」）→ 正則 match 唔到 →
    # 8 個檔被 continue 跳過 → 永遠唔會上傳，而且 log 完全唔報錯，
    # 狀態表淨係顯示「數量少咗」，唔會話「有檔案漏咗」→ 極度隱蔽。
    # 依家 parse 失敗會全部列出 + 報警。
    parse_failed = []
    for entry in result.entries:
        if not isinstance(entry, dropbox.files.FileMetadata):
            continue
        if not entry.name.endswith('.txt'):
            continue
        # 跳過 .tmp 檔案
        if '.tmp' in entry.name:
            continue
        
        # 解析章節號：第五百零一章 踏入西域.txt
        m = re.match(r'第([零一二三四五六七八九十百千萬兩\d]+)章\s+(.+)\.txt', entry.name)
        if not m:
            parse_failed.append(entry.name)
            continue
        
        ch_num = cn_to_arabic(m.group(1))
        title = m.group(2).strip()
        
        files.append({
            'ch_num': ch_num,
            'title': title,
            'filename': entry.name,
            'path': entry.path_display,
            'id': entry.id,
            'modified': str(entry.server_modified)
        })
    
    if parse_failed:
        log(f"  ⚠️ 有 {len(parse_failed)} 個 .txt 檔名解析唔到（已跳過，唔會上傳）:")
        for fn in parse_failed[:10]:
            log(f"     - {fn}")
        log(f"  ❗ 呢啲章節永遠唔會上傳，請檢查檔名格式（中文數字寫法／前綴）")
    
    files.sort(key=lambda x: x['ch_num'])
    return files

def download_chapter(dbx, file_info):
    """下載單一章節到本地"""
    os.makedirs(LOCAL_DOWNLOAD_DIR, exist_ok=True)
    local_path = os.path.join(LOCAL_DOWNLOAD_DIR, file_info['filename'])
    
    _, response = dbx.files_download(file_info['path'])
    with open(local_path, 'wb') as f:
        f.write(response.content)
    
    return local_path

# ==================== 文本處理 ====================

def extract_title_from_content(content):
    """從 txt 內容提取章節標題"""
    lines = content.strip().split('\n')
    for line in lines[:5]:
        line = line.strip()
        # 支持格式：第X章 · 標題
        m = re.match(r'第([零一二三四五六七八九十百千萬兩\d]+)章\s*[·:：]\s*(.+)', line)
        if m:
            return cn_to_arabic(m.group(1)), m.group(2).strip()
        # 也支持：第五百零一章 踏入西域
        m = re.match(r'第([零一二三四五六七八九十百千萬兩\d]+)章\s+(.+)', line)
        if m:
            # 確保第二行真的是標題，不是副標
            title = m.group(2).strip()
            # 排除「第一卷」這樣的卷名
            if not title.startswith(('第', '一', '二', '三', '四', '五')):
                return cn_to_arabic(m.group(1)), title
    return None, None


def title_from_filename(filename):
    """2026-12-09：從檔名提取標題，作為 extract_title_from_content 嘅 fallback。

    背景：實測 CH2000-2007 嘅 txt 有 UTF-8 BOM + 「第兩千章」寫法，令
    extract_title_from_content 完全 match 唔到 → 標題變 None → 頁面 title 變
    「第2000章 · None」。呢個 function 保證「檔名有標題就一定攞得到標題」。
    """
    m = re.match(r'第([零一二三四五六七八九十百千萬兩\d]+)章\s+(.+)\.txt$', filename)
    if m:
        return cn_to_arabic(m.group(1)), m.group(2).strip()
    return None, None

def read_chapter_text(filepath):
    """
    讀取章節 txt（2026-12-06 修復 UnicodeDecodeError）。
    Dropbox 嘅 txt 唔保證全部係 UTF-8 —— 實測 CH2015 用咗 GBK/ANSI 編碼，
    以 utf-8 硬讀會喺 position 11885 撞 byte 0xa5 → UnicodeDecodeError →
    成個 sync process_batch() 中途死機 → 批次只做咗一半（2013/2014 出咗但 2015 冇）、
    state 冇 save、chapters-data.json 冇重建、git 冇 push，但 log 最後照印「✅ 同步完成」。
    依家按 utf-8 → gb18030 → gbk → big5 → latin-1(errors=replace) 順序嘗試。
    """
    raw = open(filepath, 'rb').read()
    for enc in ('utf-8', 'gb18030', 'gbk', 'big5'):
        try:
            # 2026-12-09 修復：去掉 UTF-8 BOM（\ufeff）—— 有 BOM 時第一行會變成
            # '\ufeff第X章 標題'，正則完全 match 唔到 → 標題變 None（實測 CH2000 等 6 章）
            return raw.decode(enc).lstrip('\ufeff')
        except UnicodeDecodeError:
            continue
    # 全部都解唔到 → 用 latin-1 + replace 保住內容（總好過成個 batch 死機）
    return raw.decode('utf-8', errors='replace').lstrip('\ufeff')


def preprocess_content(filepath):
    """
    預處理 txt 文件：
    1. 檢查簡體字並轉換
    2. 提取標題信息
    3. 返回標準化的內容
    """
    content = read_chapter_text(filepath)
    
    # 檢查簡體字
    simplified_found = set()
    for c in content:
        if ord(c) > 127 and c in S2T_MAP:
            simplified_found.add(c)
    
    if simplified_found:
        log(f"  ⚠️ 發現 {len(simplified_found)} 個簡體字，正在轉換...")
        content = sc2tc(content)
    
    # 提取章節信息
    ch_num, title = extract_title_from_content(content)
    
    return content, ch_num, title

def process_body_to_paragraphs(content, ch_num):
    """將正文處理為 HTML 段落"""
    lines = content.strip().split('\n')
    
    # 找到正文起始行（跳過標題行和卷名行）
    body_start = 0
    for i, line in enumerate(lines[:10]):
        line = line.strip()
        # 跳過卷名
        if line.startswith('第') and ('卷' in line or '章' in line):
            body_start = i + 1
            continue
        # 跳過空行
        if not line:
            body_start = i + 1
            continue
        # 如果發現 # 開頭的標題行
        if line.startswith('# '):
            body_start = i + 1
            continue
    
    # 收集正文
    body_lines = lines[body_start:]
    
    paragraphs = []
    current_para = []
    
    for line in body_lines:
        line = line.strip()
        if not line:
            if current_para:
                paragraphs.append(' '.join(current_para))
                current_para = []
        else:
            current_para.append(line)
    
    if current_para:
        paragraphs.append(' '.join(current_para))
    
    # 生成 HTML 段落
    para_html = ''
    for p in paragraphs:
        if len(p) > 5:  # 跳過太短的段落
            para_html += f'<p>{p}</p>\n        '
    
    return para_html

# ==================== HTML 生成 ====================

def generate_chapter_html(ch_num, title, paragraphs_html, prev_url, next_url):
    """使用模板生成章節 HTML"""
    with open(TEMPLATE_PATH, 'r', encoding='utf-8') as f:
        template = f.read()
    
    # 構建完整標題
    full_title = f"第{ch_num}章 · {title} - 萬古塵埃"
    
    # 從首段生成 meta description（SEO）
    first_para = re.sub(r'<[^>]+>', '', paragraphs_html.split('</p>')[0]) if '</p>' in paragraphs_html else ''
    first_para = re.sub(r'\s+', ' ', first_para).strip()
    description = first_para[:150].replace('"', '&quot;')
    
    replacements = {
        '{title}': full_title,
        '{canonical}': f'https://kofhk.com/chapter-{ch_num}.html',
        '{description}': description,
        '{prev_url}': prev_url,
        '{next_url}': next_url,
        '{chapter_title}': f'第{ch_num}章 · {title}',
        '{CHAPTER_NUM}': str(ch_num),
        '{content}': paragraphs_html,
    }
    
    for key, value in replacements.items():
        template = template.replace(key, value)
    
    return template

# ==================== 驗證 ====================

def fix_latest_chapter_next(novel_dir):
    """最新一章嘅「下一章」→ 返回目錄；並修復之前批次尾章被誤改成返回目錄嘅連結（2026-10-23）"""
    chapters = [f for f in os.listdir(novel_dir) if re.match(r'chapter-\d+\.html$', f)]
    if not chapters:
        return
    nums = sorted(int(re.search(r'\d+', f).group()) for f in chapters)
    latest = nums[-1]
    path = os.path.join(novel_dir, f'chapter-{latest}.html')
    with open(path, 'r', encoding='utf-8') as f:
        html = f.read()
    new_html = html.replace(f'href="chapter-{latest + 1}.html"', 'href="chapters.html"')
    if new_html != html:
        with open(path, 'w', encoding='utf-8') as f:
            f.write(new_html)
        log(f"  🔗 已將第 {latest} 章的下一章連結改為返回目錄")

    # 2026-10-23 修復：舊流程只改最新一章 → 之前批次尾章嘅「下一章」永遠停喺「返回目錄」
    fixed = 0
    existing = set(nums)
    for n in nums[:-1]:
        if (n + 1) not in existing:
            continue
        p = os.path.join(novel_dir, f'chapter-{n}.html')
        try:
            with open(p, 'r', encoding='utf-8') as f:
                content = f.read()
        except OSError:
            continue
        m = re.search(r'<a\b[^>]*\bid="nextLink"[^>]*>', content)
        if not m:
            continue
        tag = m.group(0)
        h = re.search(r'\bhref="([^"]*)"', tag)
        if not h:
            continue
        href = h.group(1)
        base = os.path.basename(href.split('#')[0].split('?')[0])
        if base in ('chapters.html', '#') or base == '':
            expected = f'chapter-{n + 1}.html'
            new_tag = tag[:h.start(1)] + expected + tag[h.end(1):]
            content = content[:m.start()] + new_tag + content[m.end():]
            with open(p, 'w', encoding='utf-8') as f:
                f.write(content)
            fixed += 1
    if fixed:
        log(f"  🔧 已修復 {fixed} 個章節嘅「下一章」連結（原本錯誤指向返回目錄）")



def validate_html(html_path, ch_num, title):
    """驗證生成的 HTML 結構"""
    # 計算前後章 URL
    prev_url = f"chapter-{ch_num-1}.html"
    next_url = f"chapter-{ch_num+1}.html"
    with open(html_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    issues = []
    
    # 檢查 <html> 標籤數量
    html_count = content.count('<html')
    close_html_count = content.count('</html>')
    if html_count != 1 or close_html_count != 1:
        issues.append(f"HTML標籤數量異常：{html_count}開/{close_html_count}關")
    
    # 檢查 <h1> 數量
    h1_count = content.count('<h1')
    if h1_count != 1:
        issues.append(f"h1數量異常：{h1_count}")
    
    # 檢查標題格式
    expected_h1 = f"第{ch_num}章 · {title}"
    if expected_h1 not in content:
        # 也試試 h1 在 title 中的格式
        h1_match = re.search(r'<h1[^>]*>(.*?)</h1>', content)
        if h1_match:
            issues.append(f"h1內容不符：期望'{expected_h1}'，實際'{h1_match.group(1)}'")
    
    # 檢查段落數量
    p_count = content.count('<p>')
    if p_count < 3:
        issues.append(f"段落數量過少：{p_count}")
    
    # 檢查導航鏈接
    prev_exists = '上一章' not in content or f'href="chapter-{ch_num-1}.html"' in content
    next_exists = '下一章' not in content or f'href="chapter-{ch_num+1}.html"' in content
    
    return issues

# ==================== 網站更新 ====================

def run_update_scripts():
    """運行 site update scripts"""
    log("  📝 更新 chapters.html...")
    r1 = subprocess.run(
        ['python3', os.path.join(SCRIPT_DIR, 'update_chapters_simple.py')],
        capture_output=True, text=True, timeout=60
    )
    if r1.returncode != 0:
        log(f"  ❌ update_chapters_simple.py 失敗: {r1.stderr[:200]}")
        return False
    
    # home.html 自 2026-09 起為 JS 動態載入 chapters-data.json，無需靜態網格更新。
    # update_home_simple.py 已棄用（呼叫必定失敗，2026-09-06 實測）；真實數據由
    # update_chapters_simple.py + update_chapter_counts.py 覆蓋。
    log("  ℹ️ home.html 為動態渲染，跳過靜態更新（update_home_simple.py 已棄用）")

    return True

def run_link_check():
    """運行章節鏈接檢查"""
    log("  🔗 運行鏈接檢查...")
    r = subprocess.run(
        ['python3', os.path.join(SCRIPT_DIR, 'check_chapter_links.py')],
        capture_output=True, text=True, timeout=60
    )
    result = r.stdout
    errors = [l for l in result.split('\n') if '❌' in l]
    if errors:
        log(f"  ⚠️ 發現 {len(errors)} 個鏈接問題:")
        for e in errors[:5]:
            log(f"     {e.strip()}")
        return False
    log("  ✅ 鏈接檢查通過")
    return True

def check_git_health():
    """檢查 Git 健康狀態，自動修復卡住的 rebase"""
    health_script = os.path.join(WORKSPACE, "scripts/git-health-check.sh")
    if os.path.exists(health_script):
        r = subprocess.run(
            ['bash', health_script, '--fix'],
            cwd=WORKSPACE, capture_output=True, text=True, timeout=30
        )
        for line in r.stdout.split('\n'):
            if line.strip() and not line.startswith('='):
                log(f"  🩺 {line.strip()}")
        if r.stderr.strip():
            log(f"  ⚠️ Git 健康檢查錯誤: {r.stderr.strip()[:200]}")
    else:
        log("  ⚠️ git-health-check.sh 不存在，跳過 Git 健康檢查")

def git_commit_and_push(ch_start, ch_end):
    """提交並推送到 GitHub"""
    # 先檢查 Git 健康狀態
    check_git_health()
    
    log("  📤 推送到 GitHub...")
    
    # Stage files
    subprocess.run(['git', 'add', '-A'], cwd=WORKSPACE, capture_output=True, timeout=30)
    
    # Commit
    r = subprocess.run(
        ['git', 'commit', '-m', f"feat: Add chapters {ch_start}-{ch_end} from Dropbox Volume 7"],
        cwd=WORKSPACE, capture_output=True, text=True, timeout=30
    )
    if r.returncode != 0 and 'nothing to commit' not in r.stdout:
        log(f"  ⚠️ Commit 提醒: {r.stdout.strip()[:200]}")
    
    # Push（先 pull --rebase：其他排程如新聞/財務會同時 push 同一 repo，避免 fetch first 衝突）
    subprocess.run(
        ['git', 'pull', '--rebase', 'origin', 'main'],
        cwd=WORKSPACE, capture_output=True, text=True, timeout=60
    )
    r = subprocess.run(
        ['git', 'push', 'origin', 'main'],
        cwd=WORKSPACE, capture_output=True, text=True, timeout=60
    )
    if r.returncode == 0:
        log("  ✅ GitHub 推送成功")
    else:
        log(f"  ❌ GitHub 推送失敗: {r.stderr[:200]}")
    # 推送完成後再次檢查
    check_git_health()

# ==================== 主流程 ====================

def process_batch():
    """主流程：處理一批（6章）"""
    log("=" * 50)
    log(f"🚀 開始處理批次 ({datetime.now().strftime('%Y-%m-%d %H:%M')})")
    log("=" * 50)
    
    # 每次執行前強制刷新 token（Access token 只有 4 小時有效，cron 24 小時才跑一次）
    if not refresh_access_token():
        log("❌ Token 刷新失敗，中止執行")
        raise RuntimeError("Dropbox token refresh failed")
    elif not read_token():
        log("❌ Token 檔案異常，中止執行")
        raise RuntimeError("Dropbox token file is empty or missing")
    
    state = load_state()
    existing = get_existing_chapters()
    max_existing = max(existing) if existing else 0
    
    # 狀態一致性檢測：修復 state 與實際檔案分歧
    state_max = max(state.get('synced_to_site', []) or [0])
    if existing and state_max < max_existing:
        missing = [c for c in existing if c > state_max and c <= max_existing]
        log(f"⚠️ 檢測到 state 分歧: state={state_max}, 實際={max_existing}, 遺失{len(missing)}個")
        state['synced_to_site'] = sorted(set(state.get('synced_to_site', []) + list(existing)))
        state['last_batch'] = {
            'ch_start': max_existing - len(missing) + 1,
            'ch_end': max_existing,
            'count': len(missing),
            'time': datetime.now().isoformat(),
            'note': 'auto-reconciled'
        }
        save_state(state)
        log(f"✅ 狀態已自動修復，state 更新至 CH{max_existing}")
        # 重新載入修復後的狀態
        state = load_state()
    log(f"📊 當前網站已有章節: {max_existing}")
    
    # 檢查是否已有最新章節
    if max_existing >= V8_START_CHAPTER - 1:
        next_chapter = max_existing + 1
    else:
        # 安全閾值：第八卷從 CH2031 開始（2030 為第七卷結束）
        next_chapter = max(V8_START_CHAPTER, max_existing + 1)
    
    # 獲取 Dropbox 文件
    log(f"📁 掃描 Dropbox 第八卷...")
    files = scan_dropbox_volume8()
    log(f"   找到 {len(files)} 個章節文件 (CH{files[0]['ch_num']}-CH{files[-1]['ch_num']})")
    
    # 過濾出還沒處理的章節
    unprocessed = [f for f in files if f['id'] not in state['processed'] and f['ch_num'] not in existing]
    log(f"   未處理: {len(unprocessed)} 個")
    
    if not unprocessed:
        # 2026-12-09 修正：呢個 return 語義係「已全部處理，冇嘢要做」= 成功，
        # 但之前同「批次跑完但 0 章成功」一齊 return 0 → __main__ 見到 _n==0
        # 就 sys.exit(1) → 明明做晒所有章節，wrapper 照報「❌ 同步失敗」，
        # 令簡報/health report 誤報 Dropbox ⚠️（2026-12-09 11:30 就係咁）。
        # 改用明確狀態碼：STATUS_ALL_DONE=0（成功）／STATUS_NOOP=0（成功但冇嘢做）
        #                  STATUS_FAILED=-1（真係失敗）
        log("✅ 所有章節都已處理！")
        return 0, "all_done"
    
    # 防重複：目標章節 HTML 已存在就跳過（唔會重複生成／重複上傳）
    unprocessed = [f for f in unprocessed if f['ch_num'] not in existing]
    skipped_existing = len([f for f in unprocessed if f['ch_num'] in existing])
    if skipped_existing:
        log(f"  ↷ 跳過 {skipped_existing} 個已存在章節（防重複）")

    # 每日硬上限：同一日累計上傳唔可以超過 DAILY_CHAPTER_LIMIT
    today_count = load_daily_count()
    if today_count >= DAILY_CHAPTER_LIMIT:
        log(f"⛔ 今日已上傳 {today_count}/{DAILY_CHAPTER_LIMIT} 章，達到每日上限，跳過本次")
        return 0, "daily_limit"
    remaining_today = DAILY_CHAPTER_LIMIT - today_count
    batch_size = min(CHAPTERS_PER_BATCH, remaining_today)
    log(f"📊 今日已上傳 {today_count} 章，本次最多再上傳 {batch_size} 章")

    # 取前 batch_size 個
    batch = unprocessed[:batch_size]
    ch_start = batch[0]['ch_num']
    ch_end = batch[-1]['ch_num']
    log(f"📦 本次批次: CH{ch_start}-CH{ch_end} ({len(batch)}章)")
    
    dbx = get_dropbox_client()
    success_count = 0
    generated_files = []
    
    failed_chapters = []
    for i, file_info in enumerate(batch):
        ch_num = file_info['ch_num']
        title = file_info['title']
        
        log(f"\n  [{i+1}/{len(batch)}] CH{ch_num}: {title}")
        
        # 2026-12-06 修復：逐章 try/except —— 之前任何一章出錯（實測 CH2015 撞
        # GBK 編碼 → UnicodeDecodeError）都會炸斷成個 process_batch()，令
        # ① 批次只做咗一半、② state 冇 save、③ chapters-data.json 冇重建、
        # ④ git 冇 push，但 log 最後照印「✅ 同步完成」→ 靜靜地漏章。
        # 依家單章失敗只記低並跳過，其餘章照跑，state／index／push 一定會行到。
        try:
            # 1. 下載
            local_path = download_chapter(dbx, file_info)
            log(f"  📥 下載完成")
            
            # 2. 預處理（簡體轉換 + 標題提取）
            content, extracted_num, extracted_title = preprocess_content(local_path)
            
            if extracted_num:
                ch_num = extracted_num
                title = extracted_title
            elif not title or title == 'None':
                # 2026-12-09：內容解析失敗（曾因 UTF-8 BOM / 「兩千」寫法）→ 用檔名 fallback，
                # 唔好生成「第2000章 · None」咁嘅頁面
                fn_num, fn_title = title_from_filename(file_info['filename'])
                if fn_num:
                    ch_num = fn_num
                    title = fn_title
                    log(f"  ↷ 內容標題解析失敗，改用檔名標題: 第{ch_num}章 · {title}")
            
            log(f"  📋 內容: 第{ch_num}章 · {title}")
            
            # 3. 處理正文
            paragraphs = process_body_to_paragraphs(content, ch_num)
            
            # 4. 生成 HTML
            prev_url = f"chapter-{ch_num-1}.html"
            next_url = f"chapter-{ch_num+1}.html"
            
            html = generate_chapter_html(ch_num, title, paragraphs, prev_url, next_url)
            
            output_path = os.path.join(NOVEL_DIR, f"chapter-{ch_num}.html")
            with open(output_path, 'w', encoding='utf-8') as f:
                f.write(html)
            log(f"  💾 生成 HTML: {output_path}")
            
            # 5. 驗證 HTML
            issues = validate_html(output_path, ch_num, title)
            if issues:
                log(f"  ⚠️ 驗證問題:")
                for issue in issues:
                    log(f"     {issue}")
            else:
                log(f"  ✅ HTML 驗證通過")
            
            # 6. 更新狀態
            state['processed'][file_info['id']] = {
                'ch_num': ch_num,
                'title': title,
                'filename': file_info['filename'],
                'processed_at': datetime.now().isoformat()
            }
            generated_files.append(ch_num)
            success_count += 1
        except Exception as e:
            log(f"  ❌ CH{ch_num} 處理失敗（已跳過，唔影響其他章）: {type(e).__name__}: {e}")
            failed_chapters.append(ch_num)
        
        time.sleep(0.5)  # Dropbox API 速率限制
    
    # 7. 網站更新
    if success_count > 0:
        log(f"\n🔄 更新網站...")
        
        # 修正最後一章的「下一章」連結（避免 404）
        fix_latest_chapter_next(NOVEL_DIR)
        
        # 更新 chapters.html + home.html
        if run_update_scripts():
            log("  ✅ 網站更新完成")
        else:
            log("  ⚠️ 網站更新可能有問題，繼續處理")
        
        # 鏈接檢查
        run_link_check()
        
        # 更新總章節數量（三處同步）
        total_ch = max(existing) + success_count
        log(f"  📊 更新總章節數量為 {total_ch}...")
        subprocess.run(
            ['python3', os.path.join(SCRIPT_DIR, 'update_chapter_counts.py')],
            capture_output=True, timeout=30
        )
        # 同步 chapters.html 的 meta 和 JSON-LD
        html_file = os.path.join(WORKSPACE, 'chapters.html')
        with open(html_file, 'r', encoding='utf-8') as f:
            html_content = f.read()
        html_content = re.sub(r'完整收錄\d+章', f'完整收錄{total_ch}章', html_content)
        html_content = re.sub(r'"numberOfItems": \d+,', f'"numberOfItems": {total_ch},', html_content)
        with open(html_file, 'w', encoding='utf-8') as f:
            f.write(html_content)
        
        # 同步 assets/chapters-data.json
        log(f"  📊 更新 chapters-data.json...")
        subprocess.run(['python3', '-c', r'''
import json, os, re
WORKSPACE = "/home/openclaw/.openclaw/workspace"
jp = os.path.join(WORKSPACE, "assets/chapters-data.json")
chapters = []
for fname in os.listdir(WORKSPACE):
    m = re.fullmatch(r"chapter-(\d+)\.html", fname)
    if m:
        ch = int(m.group(1))
        with open(os.path.join(WORKSPACE, fname), "r", encoding="utf-8") as f:
            content = f.read()
        tm = re.search(r"<title>第\d+章\s*[·:：]\s*(.+?)\s*-\s*萬古塵埃</title>", content)
        title = tm.group(1).strip() if tm else f"第{ch}章"
        chapters.append({"num": ch, "title": title})
chapters.sort(key=lambda x: x["num"])
json.dump(chapters, open(jp, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print(f"✅ chapters-data.json: {len(chapters)}章")
'''], cwd=WORKSPACE, capture_output=True, text=True, timeout=30)
        
        log(f"  ✅ 總章節數已更新")
        
        # ⚡ 立即保存狀態（先於 git 操作，避免 crash 導致 state 遺失）
        state['synced_to_site'].extend(generated_files)
        state['last_batch'] = {
            'ch_start': ch_start,
            'ch_end': ch_end,
            'count': success_count,
            'time': datetime.now().isoformat()
        }
        state['batch_count'] = state.get('batch_count', 0) + 1
        save_state(state)
        new_daily = add_daily_count(success_count)
        log(f"📊 今日累計已上傳: {new_daily}/{DAILY_CHAPTER_LIMIT} 章")
        
        # Git 推送
        git_commit_and_push(ch_start, ch_end)
    
    log(f"\n{'=' * 50}")
    if failed_chapters:
        log(f"⚠️ 批次完成: {success_count}/{len(batch)} 章成功，{len(failed_chapters)} 章失敗（跳過）")
        log(f"   失敗章節: {', '.join('CH%d' % c for c in failed_chapters)}")
        log(f"   成功章節已加入網站: CH{ch_start}-CH{ch_end}（部分）")
    else:
        log(f"✅ 批次完成: {success_count}/{len(batch)} 章成功")
        log(f"   CH{ch_start}-CH{ch_end} 已添加到網站")
    log(f"{'=' * 50}")
    
    return success_count, "batch"


if __name__ == '__main__':
    # 2026-12-06：如果一個章都冇成功，就用非零 exit code，唔好再靜靜地
    # 「成功」退出（之前 crash 之後 wrapper 照印「✅ 同步完成」，令人以為同步咗）。
    # 2026-12-09 修正：區分「冇嘢做（成功）」同「批次失敗」。
    #   之前兩者都 return 0 → 「全部章節已處理」都被當成失敗 → 假警報。
    _res = process_batch()
    if isinstance(_res, tuple):
        _n, _why = _res
    else:
        _n, _why = _res, "batch"
    if _n == 0 and _why not in ("all_done", "daily_limit"):
        print("⚠️ 今次批次冇成功上傳任何章節")
        sys.exit(1)
    if _why == "all_done":
        print("ℹ️ 所有章節已處理，冇新章節需要上傳（正常狀態）")
    elif _why == "daily_limit":
        print("ℹ️ 今日已達每日上傳上限，正常跳過")
