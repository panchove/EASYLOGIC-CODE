-- MakeDescriptor(IN numbers, IN count, IN size) -> Byte Descriptor
-- Generating a descriptor for a user array parameters group of the universal structure
--
-- numbers --> flag of a numeric data type (=1 - numbers, =0 - string)
-- count   --> amount of elements: length in bytes (0 to 127) for a string, 1 to 8 for numbers
-- size    --> memory size for a number: 0, 1, 2, 4 or 8 (not taken into account for string data type) 
-- ===================================================================================================
CREATE OR REPLACE FUNCTION EasyLogicMakeDescriptor(my_numbers int, my_count int, my_size int )
RETURNS INT
AS
$$
DECLARE
 	MAX_SYMBOLS int = 127;
  MAX_NUMBERS int = 8;
	t1 int;
	t2 int;
	t3 int;
BEGIN

	IF my_numbers > 0 THEN
		IF my_count > MAX_NUMBERS THEN
			my_count = MAX_NUMBERS;

      IF my_count < 1 THEN
        my_count = 1;
			END IF;

      IF my_size < 0 THEN
	      my_size = 0;
			END IF;

      IF my_size = 3 THEN
      	my_size = 4;
			END IF;

      IF (my_size > 4 AND my_size < 8) OR (my_size > 8) THEN
        my_size = 8;
			END IF;

    ELSE

      IF my_count > MAX_SYMBOLS THEN
        my_count = MAX_SYMBOLS;
			END IF;

      IF my_count < 0 THEN
      	my_count = 0;
			END IF;
			
		END IF;
		
	END IF;

  t1 = (my_numbers = 0)::int << 7;
  t2 = (my_count - 1)::int << 4;
	
	IF my_numbers > 0 THEN
		t3 = t2 + my_size;
	ELSE
		t3 = my_count;
	END IF;
	
  RETURN t1 + t3;

END
$$
LANGUAGE plpgsql;



DO
$$
DECLARE
	i int;
	x int;
BEGIN

	RAISE INFO 'Configuracion tipo string hasta 128 caracteres por descriptor';
	RAISE INFO '=============================================================';
  FOR i IN 0..127
	LOOP
    x =	EasyLogicMakeDescriptor(0, i, 0);
		
		RAISE INFO '"Descriptor Character Size % Byte(s) Value", %', i, to_hex(x);
	END LOOP;

	RAISE INFO 'Configuracion tipo numerico hasta 9 variables por descriptor';
	RAISE INFO '============================================================';
  FOR i IN 1..8
	LOOP
    x =	EasyLogicMakeDescriptor(1, i, 0);		
		RAISE INFO '"Descriptor Numeric Var(%) Size 0 Byte(s) Value", %', i, to_hex(x);
    x =	EasyLogicMakeDescriptor(1, i, 1);		
		RAISE INFO '"Descriptor Numeric Var(%) Size 1 Byte(s) Value", %', i, to_hex(x);
    x =	EasyLogicMakeDescriptor(1, i, 2);		
		RAISE INFO '"Descriptor Numeric Var(%) Size 2 Byte(s) Value", %', i, to_hex(x);
    x =	EasyLogicMakeDescriptor(1, i, 4);		
		RAISE INFO '"Descriptor Numeric Var(%) Size 4 Byte(s) Value", %', i, to_hex(x);
    x =	EasyLogicMakeDescriptor(1, i, 8);		
		RAISE INFO '"Descriptor Numeric Var(%) Size 8 Byte(s) Value", %', i, to_hex(x);
	END LOOP;
	
END
$$
LANGUAGE plpgsql
