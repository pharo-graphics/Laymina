"
I check that `LmLayoutStudioPresenter` shows one editor per parameter of the selected layout, edits a new layout of the selected class, and draws the preview again when a parameter or the sample changes.
"
Class {
	#name : 'LmLayoutStudioPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'studio'
	],
	#category : 'Laymina-Spec2-Tests',
	#package : 'Laymina-Spec2-Tests'
}

{ #category : 'running' }
LmLayoutStudioPresenterTest >> setUp [

	super setUp.
	studio := LmLayoutStudioPresenter new
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testEditingAParameterChangesTheEditedLayout [

	studio selectLayoutClass: LmGridLayout.
	(studio editors detect: [ :each | each parameter selector = #gap ]) enter: 30.
	self assert: studio editedLayout gap equals: 30
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testEditingAParameterDrawsThePreviewAgain [

	| before |
	studio selectLayoutClass: LmGridLayout.
	before := studio previewForm.
	(studio editors detect: [ :each | each parameter selector = #columns ]) enter: 2.
	self deny: studio previewForm extent equals: before extent
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testSelectingALayoutEditsANewLayoutOfThatClass [

	studio selectLayoutClass: LmGridLayout.
	self assert: studio editedLayout class equals: LmGridLayout.
	self assert: studio editedLayout gap equals: 10
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testSelectingALayoutShowsOneEditorPerParameter [

	studio selectLayoutClass: LmGridLayout.
	self
		assert: (studio editors collect: [ :each | each parameter selector ] as: Array)
		equals: (LmGridLayout parameters collect: [ :each | each selector ] as: Array)
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testSelectingASampleDrawsIt [

	| before |
	studio selectLayoutClass: LmGridLayout.
	before := studio previewForm.
	studio selectSample: studio samples last.
	self deny: studio previewForm identicalTo: before
]
