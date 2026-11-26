"
I check that each kind of `LmParameter` gets its editor, that an editor shows the current value, and that entering a value sets it in the edited object only when the parameter accepts it.
"
Class {
	#name : 'LmParameterPresenterTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Spec2-Tests',
	#package : 'Laymina-Spec2-Tests'
}

{ #category : 'helpers' }
LmParameterPresenterTest >> editorOf: aSelector in: aLayout [

	^ LmParameterPresenter for: (aLayout class parameters detect: [ :each | each selector = aSelector ]) on: aLayout
]

{ #category : 'tests' }
LmParameterPresenterTest >> testAnyEditorClassAnswersTheEditorOfTheKind [

	self assert: (LmBooleanParameterPresenter classFor: LmParameter instanceNumber) equals: LmNumberParameterPresenter
]

{ #category : 'tests' }
LmParameterPresenterTest >> testChangeActionReceivesTheNewValue [

	| editor values |
	editor := self editorOf: #gap in: LmGridLayout new.
	values := OrderedCollection new.
	editor whenValueChangedDo: [ :each | values add: each ].
	editor enter: 25.
	editor enter: 25.
	self assert: values asArray equals: #( 25 )
]

{ #category : 'tests' }
LmParameterPresenterTest >> testChoosingALayoutClassSetsANewLayoutOfThatClass [

	| graph |
	graph := LmGraph new.
	(LmParameterPresenter for: (LmParameter layout: #layout) on: graph) enter: LmTreeLayout new.
	self assert: graph layout class equals: LmTreeLayout
]

{ #category : 'tests' }
LmParameterPresenterTest >> testChoosingTheSameLayoutClassKeepsTheLayout [

	| graph layout |
	layout := LmTreeLayout new.
	graph := LmGraph new.
	graph layout: layout.
	(LmParameterPresenter for: (LmParameter layout: #layout) on: graph) enter: LmTreeLayout new.
	self assert: graph layout identicalTo: layout
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEachKindHasItsEditor [

	| parameters |
	parameters := {
		              LmParameter instanceNumber.
		              LmParameter instanceBoolean.
		              LmParameter instancePoint.
		              LmParameter instanceChoice.
		              LmParameter instanceLayout }.
	self assert: (parameters allSatisfy: [ :each | (LmParameterPresenter classFor: each) kind = each kind ])
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEditorShowsTheCurrentValue [

	| layout |
	layout := LmGridLayout new
		          gap: 7;
		          yourself.
	self assert: (self editorOf: #gap in: layout) input number equals: 7
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringABooleanSetsTheLayout [

	| layout |
	layout := LmGridLayout new.
	(self editorOf: #isSquare in: layout) enter: false.
	self deny: layout isSquare
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringAChoiceSetsTheLayout [

	| layout |
	layout := LmTreeLayout new.
	(self editorOf: #orientation in: layout) enter: #leftRight.
	self assert: layout orientation equals: #leftRight
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringANumberBelowTheMinimumKeepsTheLayout [

	| layout |
	layout := LmGridLayout new.
	(self editorOf: #gap in: layout) enter: -5.
	self assert: layout gap equals: 10
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringANumberSetsTheLayout [

	| layout |
	layout := LmGridLayout new.
	(self editorOf: #gap in: layout) enter: 25.
	self assert: layout gap equals: 25
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringAPointSetsTheEditedObject [

	| node |
	node := LmGraph new addNode: #a extent: 40 @ 20.
	(LmParameterPresenter for: (LmParameter point: #extent) on: node) enter: 60 @ 30.
	self assert: node extent equals: 60 @ 30
]
