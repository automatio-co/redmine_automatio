module RedmineAutomatio
  class Hooks < Redmine::Hook::ViewListener
    def view_layouts_base_html_head(context = {})
      controller = context[:controller]
      return '' unless controller.is_a?(IssuesController) && controller.action_name == 'show'

      stylesheet_link_tag('automatio', plugin: 'redmine_automatio') +
        javascript_include_tag('automatio', plugin: 'redmine_automatio')
    end

    def view_issues_show_description_bottom(context = {})
      issue = context[:issue]
      return '' unless issue && User.current.allowed_to?(:use_automatio, issue.project)

      context[:controller].send(:render_to_string, partial: 'automatio/panel', locals: { issue: issue })
    end
  end
end
