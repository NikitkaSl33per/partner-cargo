# -*- coding: utf-8 -*-
import win32com.client
import os
import sys

# Force UTF-8 output
sys.stdout.reconfigure(encoding='utf-8')

word = win32com.client.Dispatch('Word.Application')
word.Visible = False
doc = word.Documents.Open(os.path.abspath('diplom_rabota.docx'))
doc.Repaginate()

print(f'Total pages: {doc.ComputeStatistics(2)}')
print()

# Iterate through paragraphs and find headings
results = []
targets = [
    'ВВЕДЕНИЕ',
    'ГЛАВА 1. ТЕОРЕТИЧЕСКАЯ ЧАСТЬ',
    '1.1 Анализ предметной области',
    '1.2 Обзор существующих аналогов',
    '1.3 Обоснование выбора технологий',
    '1.4 Описание используемых технологий',
    '1.5 Принципы построения REST API',
    '1.6 Принципы кроссплатформенной мобильной разработки',
    'ГЛАВА 2. ПРОЕКТНАЯ ЧАСТЬ',
    '2.1 Требования к системе',
    '2.2 Архитектура системы',
    '2.3 Проектирование базы данных',
    '2.4 Проектирование пользовательского интерфейса',
    '2.5 Проектирование REST API',
    '2.6 Безопасность системы',
    'ГЛАВА 3. ПРАКТИЧЕСКАЯ ЧАСТЬ',
    '3.1 Структура проекта',
    '3.2 Реализация серверной части',
    '3.3 Реализация мобильного клиента',
    '3.4 Тестирование приложения',
    '3.5 Реализация многоязычности',
    '3.6 Реализация QR-сканирования',
    'ГЛАВА 4. ОХРАНА ТРУДА И ТЕХНИКА БЕЗОПАСНОСТИ',
    '4.1 Анализ условий труда разработчика',
    '4.2 Требования к рабочему месту',
    '4.3 Пожарная и электрическая безопасность',
    '4.4 Расчёт уровня освещённости',
    '4.5 Эргономика и профилактика заболеваний',
    '4.6 Экологическая безопасность',
    'ЗАКЛЮЧЕНИЕ',
    'СПИСОК ИСПОЛЬЗОВАННЫХ ИСТОЧНИКОВ',
    'ПРИЛОЖЕНИЕ А',
    'ПРИЛОЖЕНИЕ Б',
]

found = set()
for para in doc.Paragraphs:
    text = para.Range.Text.strip()
    # Skip TOC lines (they contain tabs)
    if '\t' in text:
        continue
    for t in targets:
        if t in found:
            continue
        if text == t or (text.startswith(t) and len(text) < len(t) + 10):
            page = para.Range.Information(3)
            results.append((t, page))
            found.add(t)
            break

for title, page in results:
    print(f'{page:3d}  {title}')

doc.Close(False)
word.Quit()
