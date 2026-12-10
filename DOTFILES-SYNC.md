# 홈 dot 파일을 레포와 맞추기 (덮어쓰기 금지)

레포를 pull한 뒤 홈(`~/`)의 dot 파일에 레포의 개선을 반영하는 절차다. 어느 호스트(리눅스, 맥)에서든 같다.

- 레포 파일로 홈 파일을 **통째로 덮어쓰지 않는다.** 호스트마다 홈 파일에 그 기기 전용 줄(프록시, 사내 도구 PATH, git user/credential 등)이 있을 수 있다.
- 처음 설치하는 기기라서 홈에 파일이 없으면 그냥 복사해도 된다.
- Claude가 이 절차를 따를 때는 비교와 판단까지 하고, 바꾸는 것은 사용자가 승인한 파일만이다.

## 1. 비교 (읽기 전용)

### 레포 파일과 홈 파일 대응

| 레포 파일                                                            | 홈 파일                              | 비고                                       |
|----------------------------------------------------------------------|--------------------------------------|--------------------------------------------|
| `.bashrc`, `.vimrc`, `.gitconfig`, `.gitignore_global`, `.tmux.conf` | `~/같은 이름`                        | 두 OS 공용                                 |
| `.ideavimrc`                                                         | `~/.ideavimrc`                       | GoLand(IdeaVim)를 쓰는 기기만              |
| `.bash_profile`, `.bash_aliases`                                     | `~/같은 이름`                        | 리눅스                                     |
| `.bash_profile-Mac`, `.bash_aliases-Mac`                             | `~/.bash_profile`, `~/.bash_aliases` | 맥 (접미사를 뗀 이름)                      |
| `.go`                                                                | `~/.go`                              | 리눅스, go를 쓰는 기기                     |
| `.vifm/vifmrc`                                                       | `~/.vifm/vifmrc`                     | `~/.vifm`이 없으면 `~/.config/vifm/vifmrc` |

### 비교 스크립트

레포 루트에서 실행한다. 파일을 바꾸지 않는다. 다른 파일이 있으면 **홈 파일이 레포의 어느 커밋 버전과 같은지(base)** 찾는다.

```bash
os=$(uname); map=".bashrc:.bashrc .vimrc:.vimrc .gitconfig:.gitconfig .gitignore_global:.gitignore_global .tmux.conf:.tmux.conf .ideavimrc:.ideavimrc"
if [ "$os" = Darwin ]; then map="$map .bash_profile-Mac:.bash_profile .bash_aliases-Mac:.bash_aliases"
else map="$map .bash_profile:.bash_profile .bash_aliases:.bash_aliases .go:.go"; fi
if [ -d ~/.vifm ]; then map="$map .vifm/vifmrc:.vifm/vifmrc"; else map="$map .vifm/vifmrc:.config/vifm/vifmrc"; fi
for m in $map; do
  r=${m%%:*}; h=$HOME/${m##*:}
  [ -f "$r" ] || continue
  if [ ! -f "$h" ]; then printf '%-22s 홈에 없음\n' "$r"; continue; fi
  if cmp -s "$r" "$h"; then printf '%-22s 같음\n' "$r"; continue; fi
  base=""
  for c in $(git log --format=%h -- "$r"); do
    git show "$c:$r" 2>/dev/null | cmp -s - "$h" && { base=$c; break; }
  done
  n=$(diff "$h" "$r" | grep -c '^[<>]')
  if [ -n "$base" ]; then printf '%-22s 다름(%s줄) - 홈 = 레포 %s 버전 → 홈에만 있는 줄 없음\n' "$r" "$n" "$base"
  else printf '%-22s 다름(%s줄) - 레포의 어떤 버전과도 다름 → 홈에만 있는 줄 있음, hunk별 판단\n' "$r" "$n"; fi
done
```

## 2. 판단

| 결과            | 뜻                                           | 할 일                                   |
|-----------------|----------------------------------------------|-----------------------------------------|
| 같음            | 이미 맞음                                    | 없음                                    |
| 홈에 없음       | 아직 설치 안 함                              | 그 기기에 필요한 파일인지 확인하고 복사 |
| 다름, base 있음 | 홈은 레포의 예전 사본. 홈에만 있는 줄이 없음 | diff를 확인하고 레포 파일로 교체        |
| 다름, base 없음 | 홈에서 직접 고친 줄이 있음                   | 아래처럼 병합. 덮어쓰지 않는다          |

### base가 없을 때: 3-way 병합

1. 홈 파일과 가장 비슷한 레포 버전을 base로 고른다(`git log -- <파일>`의 커밋 중 `diff` 줄 수가 가장 적은 것).
2. 병합 결과를 임시 파일로 만든다. 홈 파일은 아직 바꾸지 않는다(Claude는 `/tmp` 대신 세션 scratchpad를 쓴다).
   ```bash
   git show <base커밋>:<레포파일> > /tmp/base
   git merge-file -p ~/<홈파일> /tmp/base <레포파일> > /tmp/merged
   ```
3. 바뀐 부분(hunk)을 셋으로 나눠 판단한다.
   - **레포에만 있는 개선** → 반영
   - **홈에만 있는 줄** → 유지. 그 기기 전용인지, 어느 기기에서나 쓸 만해서 레포에 올릴 만한지 판단한다.
   - **양쪽이 같은 곳을 다르게 고침**(`merge-file` 충돌 표시) → 사용자가 결정

### 파일별 주의

- `.gitconfig`: 레포에는 개인 `[user] name/email`이 고정되어 있다. 다른 계정을 쓰는 호스트에서는 홈의 `[user]`, `credential`, `includeIf`, `url.*.insteadOf`를 지우지 않는다. 레포의 alias와 `core.excludesfile`만 넣는다.
- `.bashrc`, `.bash_profile`: 프록시(`http_proxy` 등), 사내 도구 PATH, 기기 전용 alias, 인증서 경로 줄은 유지한다. Intel 맥은 Homebrew가 `/usr/local`에 있다. 레포의 `/opt/homebrew` 블록은 건너뛰므로 깨지지는 않는다.
- `.vimrc`: go나 node가 있는 기기는 `g:vim_dev=1`이 되어 coc, vim-go 같은 개발용 플러그인도 로드된다. 직접 정하려면 `~/.vimrc.bundles.local`에 `let g:vim_dev = 1`(또는 0).
- `.vifm/vifmrc`: 레포는 `g`(GoLand 열기) 매핑을 주석 처리했다(`gg`가 동작하지 않아서). 그 기기에서 쓰고 있었다면 다른 키로 매핑한다.

## 3. 적용과 확인

- 바꾸기 전에 오래 남는 곳에 백업한다.
  ```bash
  B=~/.dotfiles-backup/$(date +%Y%m%d-%H%M); mkdir -p "$B" && cp -p ~/.bashrc ~/.bash_profile "$B"/   # 바꿀 파일만
  ```
- 적용 후 확인:
  - `bash -n ~/.bashrc ~/.bash_profile`
  - 새 터미널에서 PATH 중복: `echo "$PATH" | tr : '\n' | sort | uniq -d` (출력이 없어야 함)
  - git: `git config --get core.excludesfile`, 레포 안에서 `git check-ignore -v --no-index x.sh`
- 사용자가 직접 실행할 것:
  - 맥: `brew install universal-ctags` (`.vimrc`가 tagbar에 `/opt/homebrew/bin/ctags`를 지정)
  - `vim +PluginInstall +qall` (`.vimrc`에 새 플러그인이 생겼을 때)
  - 새 터미널 열기

## 4. 마무리

- 홈에서 찾은 범용 개선은 레포 수정으로 제안한다(레포 `CLAUDE.md`의 확인 규칙을 따른다).
- 커밋·푸시는 사용자가 명시적으로 요청할 때만 한다.
