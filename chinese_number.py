import sys
import argparse

class ChineseNumber:
    def __init__(self):
        pass
    
    def from_chinese_number(self, token: str):
        mapping = {
            "零": 0, "〇": 0, "一": 1, "二": 2, "三": 3, "四": 4, "五": 5,
            "六": 6, "七": 7, "八": 8, "九": 9, "十": 10, "百": 100, "千": 1000,
            "萬": 10000, "億": 100000000, "兆": 10**12, "京": 10**16, "垓": 10**20,
            "秭": 10**24, "穰": 10**28, "溝": 10**32, "澗": 10**36, "正": 10**40,
            "載": 10**44, "極": 10**48, "恆河沙": 10**52, "阿僧祇": 10**56, "那由他": 10**60,
            "不可思議": 10**64, "無量大數": 10**68,
            "壹": 1, "貳": 2, "叁": 3, "肆": 4, "伍": 5, "陸": 6, "柒": 7, "捌": 8, "玖": 9,
            "拾": 10, "佰": 100, "仟": 1000, "廿": 20, "卅": 30, "卌": 40, "皕": 200, "兩": 2,
            "分": 0.1, "厘": 0.01, "毫": 0.001, "絲": 0.0001, "忽": 0.00001,
            "微": 0.000001, "點": ".", "又": "&"
        }

        def parse_integer(part):
            total, section, current = 0, 0, 0
            section_unit = 1
            for c in part:
                value = mapping.get(c)
                if value is None:
                    return None
                if isinstance(value, (int, float)):
                    if value >= 10:
                        if value >= 10000:
                            total = (total + section + current) * value
                            section, current = 0, 0
                        else:
                            section += (current or 1) * value
                            current = 0
                    else:
                        current += value
                else:
                    return None
            return total + section + current

        def parse_decimal(part):
            if not part:
                return 0.0
            result = 0.0
            for i, c in enumerate(part):
                if c not in mapping or not isinstance(mapping[c], (int, float)):
                    return None
                result += mapping[c] * 10**(-i-1)
            return result

        sep = next((i for i, c in enumerate(token) if c in ("點", "又")), None)
        int_part = token[:sep] if sep is not None else token
        dec_part = token[sep+1:] if sep is not None else ""
        
        try:
            integer = parse_integer(int_part) if int_part else 0
            if integer is None:
                return None
            decimal = parse_decimal(dec_part) if dec_part else 0.0
            if decimal is None:
                return None
            return float(integer + decimal)
        except:
            return None

    def to_chinese_number(self, number, formal=False, use_units=True):
        int_mapping = ["零","一","二","三","四","五","六","七","八","九"]
        formal_mapping = ["零","壹","貳","叁","肆","伍","陸","柒","捌","玖"]
        units = ["","十","百","千"]
        large_units = ["","萬","億","兆","京","垓","秭","穰","溝","澗","正","載",
                       "極","恆河沙","阿僧祇","那由他","不可思議","無量大數"]
        dec_units = ["分","厘","毫","絲","忽","微"]

        if formal:
            int_mapping = formal_mapping
            units = ["","拾","佰","仟"]

        def convert_integer(n):
            if n == 0: return int_mapping[0]
            result = []
            unit_index = 0
            while n > 0:
                segment = n % 10000
                if segment:
                    seg_str = ""
                    for i in range(4):
                        digit = segment % 10
                        if digit:
                            seg_str = int_mapping[digit] + units[i] + seg_str
                        elif seg_str and seg_str[0] != "零":
                            seg_str = "零" + seg_str
                        segment //= 10
                    seg_str = seg_str.rstrip("零").replace("零零","零")
                    if unit_index < len(large_units) and unit_index > 0:
                        seg_str += large_units[unit_index]
                    result.append(seg_str)
                else:
                    result.append("零")
                n //= 10000
                unit_index += 1
            return "".join(reversed(result)).strip("零")

        def convert_decimal(d, precision=6):
            result = []
            for i in range(precision):
                d *= 10
                digit = int(d)
                if digit == 0 and not result: continue
                if use_units and i < len(dec_units):
                    result.append(f"{int_mapping[digit]}{dec_units[i]}")
                else:
                    result.append(int_mapping[digit])
                d -= digit
            return "".join(result).rstrip("零")

        if not isinstance(number, (int, float)):
            return None

        if number < 0:
            return "負" + self.to_chinese_number(abs(number), formal, use_units)

        integer_part = int(number)
        decimal_part = abs(number) - abs(integer_part)

        if integer_part == 0 and decimal_part == 0:
            return int_mapping[0]
        
        chn_int = convert_integer(integer_part) if integer_part else ""
        chn_dec = "點" + convert_decimal(decimal_part) if decimal_part > 1e-6 else ""
        
        return chn_int + chn_dec

def main():
    parser = argparse.ArgumentParser(description="Convert between Chinese numbers and regular numbers")
    parser.add_argument("--from-chinese", type=str, help="Convert Chinese number to regular number")
    parser.add_argument("--to-chinese", type=float, help="Convert regular number to Chinese number")
    parser.add_argument("--formal", action="store_true", help="Use formal Chinese numbers")
    parser.add_argument("--no-units", action="store_true", help="Do not use units in Chinese number output")
    
    args = parser.parse_args()
    converter = ChineseNumber()
    
    if args.from_chinese:
        result = converter.from_chinese_number(args.from_chinese)
        if result is not None:
            print(result, flush=True) 
        else:
            print("#f", flush=True) 
    
    if args.to_chinese is not None:
        result = converter.to_chinese_number(args.to_chinese, formal=args.formal, use_units=not args.no_units)
        if result is not None:
            print(result, flush=True)
        else:
            print("#f", flush=True)  

if __name__ == "__main__":
    main()