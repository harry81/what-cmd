# Product Requirement Document (PRD)

## Project: what-cmd

### 1. 프로젝트 개요 (Overview)

* **제품명:** `what-cmd`
* **슬로건:** "Turn your thoughts into commands." (생각을 명령어로)
* **목적:** 터미널 환경(Zsh)에서 구체적인 명령어나 옵션이 기억나지 않을 때, 문맥 전환 없이 자연어로 질문하고 실행 가능한 명령어를 즉시 추천받는 도구.
* **핵심 가치:**
  * **Zero Context Switching:** 브라우저 검색 없이 터미널 안에서 해결.
  * **Privacy & Flexibility:** 로컬 LLM(Ollama)과 클라우드 LLM(OpenAI, Anthropic, Gemini) 모두 지원.

### 2. 사용자 시나리오 (User Flow)

#### 2.1. 자연어 → 명령어 변환 (Ctrl+X, A)

1. **입력:** 사용자가 터미널 프롬프트에 자연어로 의도를 적는다.
   * 예: `docker container 다 지우고 싶어`
2. **호출:** 사용자가 단축키 시퀀스 **`Ctrl+x` 누른 후 `a`**를 입력한다.
3. **처리:** `what-cmd`가 현재 프롬프트의 텍스트를 캡처하여 LLM에 전송한다. (로딩 인디케이터 표시)
4. **선택:** `fzf` 팝업창이 뜨며 추천 명령어 리스트(3~5개)가 나타난다.
   * 사용자는 방향키로 후보를 확인한다.
5. **실행:** `Enter`를 누르면 선택한 명령어가 프롬프트에 입력된다. (즉시 실행되지 않고, 사용자가 최종 확인 후 Enter를 누를 수 있게 대치됨)

#### 2.2. 명령어 설명 (Ctrl+X, E)

1. **입력:** 사용자가 터미널 프롬프트에 복잡한 명령어를 입력하거나, 히스토리에서 가져온다.
   * 예: `find . -name "*.log" -mtime +7 -exec rm {} \;`

2. **호출:** 사용자가 단축키 시퀀스 **`Ctrl+x` 누른 후 `e`**를 입력한다.
3. **처리:** `what-cmd`가 현재 프롬프트의 명령어를 캡처하여 LLM에 전송한다. (로딩 인디케이터 표시)
4. **출력:** 터미널에 명령어에 대한 상세 설명이 표시된다.
   * 각 옵션과 플래그의 의미
   * 명령어가 수행하는 작업
   * 주의사항 (위험한 명령어인 경우 경고)

5. **복귀:** 설명 확인 후 아무 키나 누르면 원래 프롬프트로 돌아간다. (명령어는 그대로 유지)

### 3. 기능 요구 사항 (Functional Specifications)

#### 3.1. ZLE (Zsh Line Editor) 통합

* **위젯 (Widget):**
  * `_what_cmd_generate`: 자연어를 명령어로 변환하는 위젯. 현재 입력 버퍼(`BUFFER`)를 읽고 LLM 응답으로 대치.
  * `_what_cmd_explain`: 현재 명령어를 설명하는 위젯. 버퍼 내용을 유지하면서 설명 표시.
* **키 바인딩 (Key Binding):** Emacs 모드 및 Vi 모드 호환성을 고려한 Key Sequence 바인딩.
  * `bindkey '^x^a' _what_cmd_generate` (자연어 → 명령어)
  * `bindkey '^x^e' _what_cmd_explain` (명령어 설명)

#### 3.2. LLM 엔진 (Backend)

* **모델 전환:** 환경변수 `WHAT_CMD_MODEL`로 간편하게 전환
  ```bash
  export WHAT_CMD_MODEL=local     # 기본값 (Ollama)
  export WHAT_CMD_MODEL=chatgpt
  export WHAT_CMD_MODEL=claude
  export WHAT_CMD_MODEL=gemini
  ```

* **사전 설정된 Provider:**

  | 모델명 | Provider | Endpoint | API Key 환경변수 |
  |--------|----------|----------|------------------|
  | `local` | Ollama | `http://localhost:11434/api/generate` | 불필요 |
  | `chatgpt` | OpenAI | `https://api.openai.com/v1/chat/completions` | `OPENAI_API_KEY` |
  | `claude` | Anthropic | `https://api.anthropic.com/v1/messages` | `ANTHROPIC_API_KEY` |
  | `gemini` | Google | `https://generativelanguage.googleapis.com/v1beta/models` | `GEMINI_API_KEY` |

* **기본 모델 설정:**
  | Provider | 기본 모델 |
  |----------|-----------|
  | `local` | `llama3.2` |
  | `chatgpt` | `gpt-4o-mini` |
  | `claude` | `claude-sonnet-4-20250514` |
  | `gemini` | `gemini-2.0-flash` |

* **시스템 프롬프트:**
  * **Generate 모드 (Ctrl+X, A):**
    * 역할: "Zsh Command Expert"
    * 제약: 설명 없이 오직 코드 블록만 반환할 것, 현재 OS(Linux/macOS)에 맞는 명령어 추천.
  * **Explain 모드 (Ctrl+X, E):**
    * 역할: "Zsh Command Explainer"
    * 출력 형식: 명령어의 각 부분을 분해하여 설명, 위험한 명령어일 경우 ⚠️ 경고 표시.

#### 3.3. UI / UX

* **Generate 모드 (fzf 인터페이스):**
  * LLM 응답을 파싱하여 `fzf` 파이프라인으로 전달.
  * `--height 40% --layout=reverse --border` 옵션으로 깔끔한 뷰 제공.
  * Preview 창을 통해 명령어에 대한 짧은 설명(주석) 표시.

* **Explain 모드 (인라인 출력):**
  * 현재 프롬프트 아래에 설명 박스 표시.
  * 출력 형식:
    ```
    ┌─ Command Explanation ─────────────────────────┐
    │ find . -name "*.log" -mtime +7 -exec rm {} \; │
    ├───────────────────────────────────────────────┤
    │ find .          : 현재 디렉토리에서 검색       │
    │ -name "*.log"   : .log 확장자 파일 필터        │
    │ -mtime +7       : 7일 이상 된 파일             │
    │ -exec rm {} \;  : 찾은 파일 삭제               │
    │                                               │
    │ ⚠️  주의: 파일이 영구 삭제됩니다               │
    └───────────────────────────────────────────────┘
    Press any key to continue...
    ```
  * 아무 키나 누르면 설명 박스가 사라지고 원래 프롬프트 복원.

### 4. 기술 스택 및 의존성 (Tech Stack)

* **Core Language:** Zsh Shell Script (Posix 호환성보다는 Zsh 특화 기능 활용)

* **Dependencies:**
  * `curl`: API 요청용.
  * `jq`: JSON 응답 파싱 및 데이터 추출.
  * `fzf`: 대화형 선택 인터페이스.

* **의존성 체크:**
  * 플러그인 로드 시 필수 의존성 자동 검사.
  * 미설치 시 친절한 안내 메시지 출력:
    ```
    [what-cmd] Error: Required dependency 'jq' not found.
    Install with:
      - macOS:  brew install jq
      - Ubuntu: sudo apt install jq
      - Arch:   sudo pacman -S jq
    ```
  * 의존성 누락 시 플러그인 기능 비활성화 (에러 방지).

* **Compatibility:** macOS (Homebrew), Linux (apt, yum, pacman).

### 5. 배포 및 설치 전략 (Distribution)

#### 5.1. 파일 구조

```text
what-cmd/
├── README.md           # 프로젝트 소개 및 사용법
├── what-cmd.plugin.zsh # 메인 로직 (ZLE 위젯, API 호출, fzf 연동)
├── bin/                # (선택) 별도 실행 바이너리가 필요한 경우
└── install.sh          # 원클릭 설치 스크립트

```

#### 5.2. 설치 방법

* **Oh My Zsh / Zinit 사용자:** 플러그인 디렉토리에 클론 후 활성화.
* **수동 설치:**
```bash
git clone https://github.com/username/what-cmd.git ~/.what-cmd
source ~/.what-cmd/what-cmd.plugin.zsh

```



### 6. 개발 마일스톤 (Roadmap)

* **v0.1.0 (MVP):**
  * 기본 ZLE 위젯 구현 (`_what_cmd_generate`, `_what_cmd_explain`).
  * `curl` + `jq`로 OpenAI API 연동.
  * 자연어 → 명령어 변환 (Ctrl+X, A).
  * 명령어 설명 기능 (Ctrl+X, E).

* **v0.2.0 (Local & UI):**
  * Ollama 지원 추가.
  * `fzf`를 통한 다중 선택 기능 구현.

* **v0.3.0 (Configuration):**
  * 설정 파일 분리.

* **v1.0.0 (Release):**
  * 설치 스크립트 작성.
  * 데모 GIF 제작 및 GitHub 배포.
