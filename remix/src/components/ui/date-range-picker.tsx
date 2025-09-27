"use client"

import * as React from "react"
import { CalendarIcon } from "lucide-react"
import { cn } from "@/lib/utils"
import { Button } from "@/components/ui/button"
import { Calendar } from "@/components/ui/calendar"
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from "@/components/ui/popover"
import { DateRange } from "react-day-picker"
import { format } from "date-fns"
import { zhCN } from "date-fns/locale"

interface DateRangePickerProps {
  date?: DateRange
  onDateChange?: (date: DateRange | undefined) => void
  initialDate?: DateRange
}

function DateRangePicker({
  date,
  onDateChange,
  initialDate = {
    from: new Date(new Date().setDate(new Date().getDate() - 30)),
    to: new Date(),
  },
}: DateRangePickerProps) {
  const [open, setOpen] = React.useState(false)

  return (
    <Popover open={open} onOpenChange={setOpen}>
      <PopoverTrigger asChild>
        <Button
          variant="outline"
          size="sm"
          className={cn(
            "w-[260px] justify-start text-left font-normal",
            !date && "text-muted-foreground"
          )}
        >
          <CalendarIcon className="mr-2 h-4 w-4" />
          {date?.from ? (
            date.to ? (
              `${format(date.from, "PPP", { locale: zhCN })} - ${format(date.to, "PPP", { locale: zhCN })}`
            ) : (
              format(date.from, "PPP", { locale: zhCN })
            )
          ) : (
            <span>选择日期范围</span>
          )}
        </Button>
      </PopoverTrigger>
      <PopoverContent className="w-auto p-0" align="start">
        <Calendar
          initialFocus
          mode="range"
          defaultMonth={date?.from}
          selected={date}
          onSelect={onDateChange}
          numberOfMonths={2}
          onDayClick={() => setOpen(false)}
          locale={zhCN}
        />
      </PopoverContent>
    </Popover>
  )
}

export { DateRangePicker }