# KanbunSE

A Classical Chinese S-Expression Programming Language. KanbunSE bridges the gap between classical Chinese literature and modern computational thinking. 

## Features
* **Cultural Authenticity**: Syntax closely follows Classical Chinese grammar patterns and linguistic structures.
* **Modern Functionality**: Full-featured programming language with comprehensive programming capabilities.
* **Chinese Numeral Support**: Automatic conversion between Arabic numerals and traditional Chinese numerals.
* **Comprehensive Object Model**: Full inheritance hierarchy support based on struct definition, method overriding, and polymorphism.
* **Advanced Error Reporting**: All error messages presented in Classical Chinese.

## Architecture
The KanbunSE interpreter employs a multi-stage architecture designed for extensibility and maintainability.



## System Requirements
* **OS**: macOS 10.14+ / Windows 10+ / Ubuntu 18.04+.
* **Racket**: 8.0 (8.11+ recommended).
* **Python**: 3.6 (3.10+ recommended).

## Quick Start

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd KanbunSE
   ```

2. Test the interpreter:
   ```bash
   racket main.rkt example.kse
   ```

## Project Structure

- `main.rkt`: Primary interpreter engine.
- `oo-module.rkt`: Object-oriented programming module.
- `chinese_number.py`: Chinese numeral conversion utility.
- `example.kse`: Basic feature demonstration.
- `oo.kse`: Advanced OOP examples.

## Syntax Quick Reference

### Variable Assignment
- Classical Declaration Style: `(姓名 者 「張三」 也)`
- Naming Style: `(名 二十五 以 年齡)`

### Arithmetic Operations
- Pattern: `(operator operand₁ 以 operand₂)`
- Example: `(加 三 以 四)`

### Control Flow
- If-Then-Else: `(若 condition 則 then-branch 若非 else-branch)`
- Fixed Loop: `(為 body times 遍)`

### Functions
- Definition: `(夫 (param1 param2...) body)`
- Invocation: `(施 function 於 arguments)`

---
*「程式之美,在於文化與技術之交融」*
*The beauty of programming lies in the fusion of culture and technology*
