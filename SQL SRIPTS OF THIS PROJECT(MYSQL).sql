CREATE TABLE pan_numbers (
    Pan_Number VARCHAR(20)
);
select * from pan_numbers;
select count(*) from pan_numbers;


-- 1. Check for duplicates
select Pan_Number,count(*) as count
from pan_numbers
group by Pan_Number
having count(*)>1;

select count(distinct Pan_Number) from pan_numbers;

-- 2.. Identify and handle missing data
select count(*) from pan_numbers where Pan_Number="";


-- 3. Handle leading/trailing spaces
select *
from pan_numbers
where Pan_Number <> trim(Pan_Number);

-- 4. Incorrect Letter case
select * from pan_numbers where BINARY Pan_Number <> BINARY  upper(Pan_Number);

-- Cleaned Dataset
select distinct upper(trim(Pan_Number)) as pan_number
from pan_numbers
where Pan_Number <>""
and trim(Pan_Number) <> "";


-- Function to check if adjacent characters are repetative. 
-- Returns 1 if adjacent characters are adjacent else returns 0

delimiter $$
create function fn_check_adjacent_repetition(p_str varchar(255))
returns boolean
deterministic
begin
	declare i int default 1;
    while i<char_length(p_str) do
		if substring(p_str,i,1)=substring(p_str,i+1,1)	then
			return 1;
		end if;
        set i=i+1;
        end while;
		return 0;
end$$
delimiter ;




-- Function to check if characters are sequencial such as ABCDE, LMNOP, XYZ etc. 
-- Returns 1 if characters are sequencial else returns 0

drop function if exists fn_check_sequence_characters;
delimiter $$
create function fn_check_sequence_characters(p_str varchar(255))
returns boolean
deterministic
begin
	declare i int default 1;
    while i<char_length(p_str) do
		if ascii(substring(p_str,i+1,1))-ascii(substring(p_str,i,1)) <> 1	then
			return 0; -- Not forming a sequence 
		end if;
        set i=i+1;
        end while;
		return 1; -- Forming a sequence
end$$
delimiter ;




-- Valid Invalid PAN categorization
create view vw_valid_invalid_pans
as
with cte_cleaned_pan as
	(select distinct upper(trim(Pan_Number)) as pan_number
	from pan_numbers
	where Pan_Number <> ""
	and trim(Pan_Number) <> ""),
	cte_valid_pan as 
		(select *
		from cte_cleaned_pan
		where fn_check_adjacent_repetition(pan_number)=0
		and fn_check_sequence_characters(substring(pan_number,1,5))=0
		and fn_check_sequence_characters(substring(pan_number,6,4))=0
		and   pan_number   regexp  '^[A-Z]{5}[0-9]{4}[A-Z]{1}$')
select cld.pan_number,
case when vld.pan_number is null 
			then "Invalid Pan"
		else "Valid Pan"
	end as status
from cte_cleaned_pan cld
left join cte_valid_pan vld on
cld.pan_number=vld.pan_number;


-- Summary report
with cte as
	(select
		(select count(*) from pan_numbers) as total_records_processed,
		sum(case when status = "Invalid Pan" then 1 else 0 end) as total_invalid_pans,
		sum(case when status = "valid Pan" then 1 else 0 end) as total_valid_pans
		from vw_valid_invalid_pans)
	select total_records_processed,
    total_valid_pans,
    total_invalid_pans, 
    total_records_processed- (total_valid_pans + total_invalid_pans) as missing_incomplete_pans 
    from cte;
    


