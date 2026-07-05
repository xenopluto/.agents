# 리팩토링 기법 상세 가이드

> SKILL.md에서 참조하는 레퍼런스. 7개 카테고리별 기법 상세 및 Python 예시.

---

## 1. 기본적인 기법

| 기법 | 반대 방향 | 요약 | 관련 스멜 |
|------|----------|------|----------|
| **함수추출하기** (Extract Function) | ↔ Inline Function | 코드 조각을 목적을 설명하는 함수로 추출 | 중복코드, 긴함수, 가변데이터 |
| **함수인라인하기** (Inline Function) | ↔ Extract Function | 함수 본문이 이름만큼 명확할 때 호출부에 직접 삽입 | 산탄총수술, 성의없는요소 |
| **변수추출하기** (Extract Variable) | ↔ Inline Variable | 복잡한 표현식을 이름 있는 변수로 분리 | — |
| **변수인라인하기** (Inline Variable) | ↔ Extract Variable | 변수가 표현식보다 더 명확하지 않을 때 표현식으로 교체 | — |
| **함수선언바꾸기** (Change Function Declaration) | — | 함수 이름/매개변수 시그니처 변경 | 기이한이름, 추측성일반화 |
| **변수캡슐화하기** (Encapsulate Variable) | — | public 필드를 private으로, 접근자 제공 | 전역데이터, 가변데이터 |
| **변수이름바꾸기** (Rename Variable) | — | 목적을 드러내는 이름으로 변경 | 기이한이름 |
| **매개변수객체만들기** (Introduce Parameter Object) | — | 함께 다니는 파라미터 그룹을 객체로 교체 | 긴함수, 긴매개변수목록, 데이터뭉치 |
| **여러함수를클래스로묶기** (Combine Functions into Class) | — | 공통 데이터로 동작하는 함수들을 클래스로 묶기 | 긴매개변수목록, 가변데이터 |
| **여러함수를변환함수로묶기** (Combine Functions into Transform) | — | 파생값 계산 함수들을 변환 함수로 묶기 | 가변데이터 |
| **단계쪼개기** (Split Phase) | — | 서로 다른 두 가지 일을 하는 코드를 별도 모듈로 분리 | 뒤엉킨변경 |

```python
# 함수추출하기
# Before
def print_owing(self):
    self.print_banner()
    print("name:", self.name)
    print("amount:", self.get_outstanding())

# After
def print_owing(self):
    self.print_banner()
    self.print_details(self.get_outstanding())

def print_details(self, outstanding):
    print("name:", self.name)
    print("amount:", outstanding)
```

---

## 2. 캡슐화 연관 기법

| 기법 | 반대 방향 | 요약 | 관련 스멜 |
|------|----------|------|----------|
| **필드캡슐화하기** (Encapsulate Field) | — | 레코드 구조를 데이터 객체로 변환 | 데이터클래스 |
| **컬렉션캡슐화하기** (Encapsulate Collection) | — | 컬렉션을 read-only 반환, add/remove 메서드 제공 | 데이터클래스 |
| **기본형을객체로바꾸기** (Replace Primitive with Object) | — | Primitive에 데이터/행동이 필요하면 객체로 전환 | 기본형집착 |
| **임시변수를질의함수로바꾸기** (Replace Temp With Query) | — | 표현식을 메서드로 추출, 임시변수 대체 | 중복코드, 긴함수 |
| **클래스추출하기** (Extract Class) | ↔ Inline Class | 두 가지 일을 하는 클래스를 분리 | 뒤엉킨변경, 데이터뭉치, 거대한클래스 |
| **클래스인라인하기** (Inline Class) | ↔ Extract Class | 할 일이 거의 없는 클래스를 다른 클래스로 흡수 | 산탄총수술, 성의없는요소 |
| **위임숨기기** (Hide Delegate) | ↔ Remove Middle Man | 서버에 위임 메서드를 추가해 클라이언트가 직접 참조 안 하게 | 메시지체인 |
| **중개자제거하기** (Remove Middle Man) | ↔ Hide Delegate | 단순 위임만 하는 중개자를 제거하고 직접 접근 | 중개자 |
| **알고리즘교체하기** (Substitute Algorithm) | — | 더 명확한 알고리즘으로 교체 | 중복코드, 긴함수 |

```python
# 임시변수를질의함수로바꾸기
# Before
def calculate_total():
    base_price = quantity * item_price
    if base_price > 1000:
        return base_price * 0.95
    return base_price * 0.98

# After
def calculate_total():
    if base_price() > 1000:
        return base_price() * 0.95
    return base_price() * 0.98

def base_price():
    return quantity * item_price
```

---

## 3. 기능 이동 연관 기법

| 기법 | 반대 방향 | 요약 | 관련 스멜 |
|------|----------|------|----------|
| **함수옮기기** (Move Function) | — | 더 많이 사용되는 클래스로 함수 이동 | 뒤엉킨변경, 기능편애 |
| **필드옮기기** (Move Field) | — | 더 많이 사용되는 클래스로 필드 이동 | 산탄총수술 |
| **문장을함수로옮기기** (Move Statements into Function) | ↔ Move Statements to Callers | 함수 호출마다 반복되는 코드를 함수 본문으로 이동 | — |
| **문장을호출한곳으로옮기기** (Move Statements to Callers) | ↔ Move Statements into Function | 일부 호출에서만 달라지는 동작을 호출부로 이동 | — |
| **인라인코드를함수호출로바꾸기** (Replace Inline Code With Function Call) | — | 기존 함수와 동일한 인라인 코드를 함수 호출로 교체 | — |
| **문장슬라이드하기** (Slide Statements) | — | 관련 코드를 한 곳으로 모으기 | 중복코드, 가변데이터 |
| **반복문쪼개기** (Split Loop) | — | 두 가지 작업을 하는 반복문을 분리 | 긴함수, 반복문 |
| **반복문을파이프라인으로바꾸기** (Replace Loop with Pipeline) | — | 반복문을 filter/map 등 파이프라인으로 교체 | 반복문 |
| **죽은코드제거하기** (Remove Dead Code) | — | 사용되지 않는 코드 삭제 | 추측성일반화 |

```python
# 반복문을파이프라인으로바꾸기
# Before
names = []
for p in people:
    if p.job == "programmer":
        names.append(p.name)

# After
names = [p.name for p in people if p.job == "programmer"]
```

---

## 4. 데이터 조직화 연관 기법

| 기법 | 반대 방향 | 요약 | 관련 스멜 |
|------|----------|------|----------|
| **변수쪼개기** (Split Variable) | — | 여러 목적으로 사용되는 변수를 각 목적별로 분리 | 가변데이터 |
| **필드이름바꾸기** (Rename Field) | — | 목적을 드러내는 이름으로 필드명 변경 | 기이한이름 |
| **파생변수를질의함수로바꾸기** (Replace Derived Variable with Query) | — | 계산으로 구할 수 있는 변수를 제거하고 함수로 대체 | 가변데이터 |
| **참조를값으로바꾸기** (Change Reference to Value) | ↔ Change Value to Reference | 내부 객체를 불변 값 객체로 처리 | 가변데이터 |
| **값을참조로바꾸기** (Change Value to Reference) | ↔ Change Reference to Value | 같은 논리적 데이터의 복사본을 단일 참조로 통합 | — |
| **매직리터럴바꾸기** (Replace Magic Literal) | — | 의미 있는 리터럴을 상수로 추출 | — |

```python
# 변수쪼개기
# Before
temp = 2 * (height + width)
print(temp)
temp = height * width
print(temp)

# After
perimeter = 2 * (height + width)
print(perimeter)
area = height * width
print(area)

# 매직리터럴바꾸기
GRAVITATIONAL_CONST = 9.81

def potential_energy(mass, height):
    return mass * height * GRAVITATIONAL_CONST
```

---

## 5. 조건부 로직 간소화 연관 기법

| 기법 | 반대 방향 | 요약 | 관련 스멜 |
|------|----------|------|----------|
| **조건문분해하기** (Decompose Conditional) | — | 복잡한 if-then-else를 함수로 추출 | 긴함수 |
| **조건식통합하기** (Consolidate Conditional Expression) | — | 결과가 같은 조건들을 하나의 조건식으로 합치기 | 중복코드 |
| **중첩조건문을보호구문으로바꾸기** (Replace Nested Conditional With Guard Clauses) | — | 특수 케이스를 Guard Clause로, 정상 경로를 명확히 | — |
| **조건부로직을다형성으로바꾸기** (Replace Conditional with Polymorphism) | — | 타입에 따른 조건부 로직을 서브클래스 오버라이딩으로 대체 | 긴함수, 기본형집착, 반복되는Switch문 |
| **특이케이스추가하기** (Introduce Special Case) | — | null 등 특수 케이스를 Special Case 객체로 처리 | 임시필드 |
| **어서션추가하기** (Introduce Assertion) | — | 코드가 가정하는 전제조건을 명시적으로 표현 | — |
| **제어플래그를탈출문으로바꾸기** (Replace Control Flag with Break) | — | boolean 제어 플래그를 `break`/`return`으로 교체 | — |

```python
# 중첩조건문을보호구문으로바꾸기
# Before
def get_pay_amount(self):
    if self.is_dead:
        result = dead_amount()
    else:
        if self.is_separated:
            result = separated_amount()
        else:
            result = normal_pay_amount()
    return result

# After
def get_pay_amount(self):
    if self.is_dead:
        return dead_amount()
    if self.is_separated:
        return separated_amount()
    return normal_pay_amount()

# 조건부로직을다형성으로바꾸기
# Before
class Bird:
    def get_speed(self):
        if self.type == EUROPEAN:
            return self.get_basespeed()
        elif self.type == AFRICAN:
            return self.get_basespeed() - self.get_loadfactor() * self.number_of_coconuts
        raise Exception("Unknown type")

# After
class European(Bird):
    def get_speed(self): return self.get_basespeed()

class African(Bird):
    def get_speed(self): return self.get_basespeed() - self.get_loadfactor() * self.number_of_coconuts
```

---

## 6. API 연관 기법

| 기법 | 반대 방향 | 요약 | 관련 스멜 |
|------|----------|------|----------|
| **질의함수와변경함수분리하기** (Separate Query from Modifier) | — | 값 반환과 상태 변경 함수를 각각 분리 | 가변데이터 |
| **함수매개변수화하기** (Parameterize Function) | — | 유사하지만 값이 다른 여러 메서드를 매개변수로 통합 | 중복코드 |
| **플래그인수제거하기** (Remove Flag Argument) | ↔ Parameterize Function | 플래그 파라미터를 제거하고 함수 분리 | 긴매개변수목록 |
| **객체통째로넘기기** (Preserve Whole Object) | — | 여러 값 대신 객체 자체를 전달 | 긴함수, 긴매개변수목록 |
| **매개변수를함수호출로바꾸기** (Replace Parameter with Method Call) | ↔ Replace Query with Parameter | 파라미터 값을 함수 내부에서 직접 호출로 대체 | 긴매개변수목록 |
| **질의함수를매개변수로바꾸기** (Replace Query with Parameter) | ↔ Replace Parameter with Method Call | 전역 참조 등 의존성을 파라미터로 노출 | 긴매개변수목록 |
| **세터제거하기** (Remove Setting Method) | — | 생성 시에만 설정되는 필드의 setter 제거 | 가변데이터, 데이터클래스 |
| **생성자를팩터리함수로바꾸기** (Replace Constructor With Factory Function) | — | 단순 생성 이상의 로직이 필요할 때 팩터리 함수 사용 | — |
| **함수를명령으로바꾸기** (Replace Function with Command) | ↔ Replace Command with Function | 긴 함수를 Command 객체로 변환 | 긴함수 |
| **명령을함수로바꾸기** (Replace Command with Function) | ↔ Replace Function with Command | 단순한 Command 객체를 일반 함수로 단순화 | — |
| **수정된값반환하기** (Return Modified Value) | — | 변수를 직접 수정하는 대신 수정된 값을 반환 | — |
| **오류코드를예외로바꾸기** (Replace Error Code with Exception) | — | 에러 코드 반환 대신 예외 발생 | — |
| **예외를사전확인으로바꾸기** (Replace Exception with Precheck) | — | 미리 확인할 수 있는 예외를 사전 조건 검사로 교체 | — |

```python
# 오류코드를예외로바꾸기
# Before
def withdraw(self, amount):
    if amount > self.balance:
        return -1
    self.balance -= amount
    return 0

# After
def withdraw(self, amount):
    if amount > self.balance:
        raise BalanceException()
    self.balance -= amount

# 예외를사전확인으로바꾸기
# Before
def get_value_for_period(self, period_number):
    try:
        return self.values[period_number]
    except IndexError:
        return 0

# After
def get_value_for_period(self, period_number):
    if period_number >= len(self.values):
        return 0
    return self.values[period_number]
```

---

## 7. 상속 연관 기법

| 기법 | 반대 방향 | 요약 | 관련 스멜 |
|------|----------|------|----------|
| **메서드올리기** (Pull Up Method) | ↔ Push Down Method | 서브클래스에 동일한 메서드를 슈퍼클래스로 이동 | 중복코드 |
| **필드올리기** (Pull Up Field) | ↔ Push Down Field | 서브클래스에 동일한 필드를 슈퍼클래스로 이동 | 중복코드 |
| **생성자본문올리기** (Pull Up Constructor Body) | — | 서브클래스 생성자의 공통 부분을 슈퍼클래스 생성자로 이동 | 중복코드 |
| **메서드내리기** (Push Down Method) | ↔ Pull Up Method | 일부 서브클래스에서만 쓰이는 메서드를 해당 서브클래스로 이동 | 상속포기 |
| **필드내리기** (Push Down Field) | ↔ Pull Up Field | 일부 서브클래스에서만 쓰이는 필드를 해당 서브클래스로 이동 | 상속포기 |
| **타입코드를서브클래스로바꾸기** (Replace Type Code with Subclasses) | ↔ Remove Subclass | 타입 코드를 서브클래스로 대체 | 기본형집착, 반복되는Switch문 |
| **서브클래스제거하기** (Remove Subclass) | ↔ Replace Type Code with Subclasses | 거의 하는 일 없는 서브클래스를 슈퍼클래스 필드로 대체 | — |
| **슈퍼클래스추출하기** (Extract Superclass) | — | 유사한 두 클래스의 공통 부분을 슈퍼클래스로 추출 | 거대한클래스 |
| **계층합치기** (Collapse Hierarchy) | — | 슈퍼-서브클래스 차이가 별로 없으면 병합 | 성의없는요소 |
| **서브클래스를위임으로바꾸기** (Replace Subclass with Delegation) | — | 서브클래스를 위임 객체(Composition)로 대체 | 중개자, 상속포기 |
| **슈퍼클래스를위임으로바꾸기** (Replace Superclass with Delegation) | — | 슈퍼클래스 일부만 사용하는 경우 상속 대신 위임으로 전환 | 중개자, 상속포기 |
| **위임을상속으로바꾸기** (Replace Delegation with Inheritance) | — | 위임 클래스의 모든 메서드를 사용할 때 상속으로 단순화 | 중개자 |

```python
# 서브클래스를위임으로바꾸기 ("상속보다는 컴포지션을 사용하라")
# Before
class Stack(List):
    pass

# After
class Stack:
    def __init__(self):
        self.storage = List()
```
