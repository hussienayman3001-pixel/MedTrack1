export type Profile={id:string;username:string;display_name:string;role:'admin'|'student';is_active:boolean;hide_study_status:boolean};
export type StudyGoal={id:string;title:string;module_codes:string[];starts_on:string;deadline:string;target_sessions:number;completed_at:string|null};
