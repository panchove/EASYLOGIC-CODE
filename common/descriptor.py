# MakeDescriptor(IN numbers, IN count, IN size) -> Byte Descriptor
# Generating a descriptor for a user array parameters group of the universal structure
#
# numbers --> flag of a numeric data type (=1 - numbers, =0 - string)
# count   --> amount of elements: length in bytes (0 to 127) for a string, 1 to 8 for numbers
# size    --> memory size for a number: 0, 1, 2, 4 or 8 (not taken into account for string data type) 
# ===================================================================================================
def MakeDescriptor(numbers, count, size):
  MAX_SYMBOLS = 127
  MAX_NUMBERS = 8

  if numbers:
    if count > MAX_NUMBERS:
      count = MAX_NUMBERS

      if count < 1:
        count = 1

      if size < 0:
	      size = 0

      if size == 3:
      	size = 4

      if (size > 4 and size < 8) or (size > 8):
        size = 8

    else:

      if count > MAX_SYMBOLS:
        count = MAX_SYMBOLS

      if count < 0:
      	count = 0

  t1 = (numbers == 0) << 7
  t2 = (count - 1) << 4  
  t3 = t2 + size if numbers else count

  #print(f"t1 => {t1} t2 => {t2} t3 => {t3}")

  return t1 + t3;

def main():
  #String
  for i in range(0,128):
    x =	MakeDescriptor(0, i, 0)
    print(f"Descriptor String len({i}) Value", hex(x))

  for i in range(1, 9):
    x = MakeDescriptor(1, i, 0)
    print(f"Descriptor Numeric Var({i}) Size 0 Byte(s) Value", hex(x))
    x = MakeDescriptor(1, i, 1)
    print(f"Descriptor Numeric Var({i}) Size 1 Byte(s) Value", hex(x))
    x = MakeDescriptor(1, i, 2)
    print(f"Descriptor Numeric Var({i}) Size 2 Byte(s) Value", hex(x))
    x = MakeDescriptor(1, i, 4)
    print(f"Descriptor Numeric Var({i}) Size 4 Byte(s) Value", hex(x))
    x = MakeDescriptor(1, i, 8)
    print(f"Descriptor Numeric Var({i}) Size 8 Byte(s) Value", hex(x))

if __name__ == '__main__':
	main()